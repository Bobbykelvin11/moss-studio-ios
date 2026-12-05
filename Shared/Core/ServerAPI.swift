import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct GenerateParams: Codable, Equatable {
    public var prompt: String
    public var negative_prompt: String
    public var steps: Int
    public var guidance: Double
    public var width: Int
    public var height: Int
    public var seed: Int?
    public var lora_scale: Double
    public var count: Int
    public var adult: Bool
    public var wait: Bool = false
    public var format: String = "base64"

    public init(prompt: String, negative: String = "", steps: Int = 30, guidance: Double = 3.0, width: Int = 1024, height: Int = 1024,
                seed: Int? = nil, loraScale: Double = 0.8, count: Int = 1, adult: Bool = true) {
        self.prompt = prompt; self.negative_prompt = negative; self.steps = steps; self.guidance = guidance
        self.width = width; self.height = height; self.seed = seed; self.lora_scale = loraScale
        self.count = count; self.adult = adult
    }
}

public struct HealthInfo: Codable, Equatable {
    public var ok: Bool
    public var loaded: Bool
    public var loading: Bool
    public var error: String?
    public var mode: String?
    public var gpu: String?
    public var vram_gb: Double?
    public var auth: Bool?
}

public struct JobInfo: Codable, Equatable {
    public var status: String          // queued | running | done | error
    public var progress: Double?
    public var images: [String]?
    public var seed: Int?
    public var seconds: Double?
    public var error: String?
}

public struct JobStart: Codable { public var job_id: String }

public enum MossError: LocalizedError, Equatable {
    case notConfigured, badURL, wrongToken, http(Int, String), network(String), blocked(String), server(String)
    public var errorDescription: String? {
        switch self {
        case .notConfigured: return "Add your server URL and token in Settings first."
        case .badURL: return "That server URL doesn't look right. It should start with https://"
        case .wrongToken: return "The server rejected your token. Copy it again from the server screen."
        case .http(let c, let m): return "Server error \(c): \(m)"
        case .network(let m): return "Can't reach the server (\(m)). It may be stopped, or the tunnel address changed."
        case .blocked(let m): return m
        case .server(let m): return m
        }
    }
}

public enum ConnectionString {
    /// Accepts "https://x.trycloudflare.com", "URL|TOKEN" (the server's one-tap code) or "moss://connect?url=..&token=..".
    public static func parse(_ raw: String) -> (url: String, token: String?) {
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let comps = URLComponents(string: s), comps.scheme == "moss",
           let u = comps.queryItems?.first(where: { $0.name == "url" })?.value {
            return (normalizeURL(u), comps.queryItems?.first(where: { $0.name == "token" })?.value)
        }
        if let bar = s.firstIndex(of: "|") {
            let u = String(s[..<bar]).trimmingCharacters(in: .whitespaces)
            let t = String(s[s.index(after: bar)...]).trimmingCharacters(in: .whitespaces)
            return (normalizeURL(u), t.isEmpty ? nil : t)
        }
        return (normalizeURL(s), nil)
    }

    public static func normalizeURL(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.isEmpty { return s }
        if !s.lowercased().hasPrefix("http") { s = "https://" + s }
        while s.hasSuffix("/") { s.removeLast() }
        return s
    }
}

public final class MossClient {
    public let baseURL: String
    public let token: String
    private let session: URLSession

    public init(baseURL: String, token: String, session: URLSession = .shared) {
        self.baseURL = ConnectionString.normalizeURL(baseURL)
        self.token = token
        self.session = session
    }

    private func request(_ path: String, method: String = "GET", body: Data? = nil, timeout: TimeInterval = 30) throws -> URLRequest {
        guard !baseURL.isEmpty, !token.isEmpty else { throw MossError.notConfigured }
        guard let url = URL(string: baseURL + path), url.scheme?.hasPrefix("http") == true, url.host != nil else { throw MossError.badURL }
        var r = URLRequest(url: url, timeoutInterval: timeout)
        r.httpMethod = method
        r.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if let body { r.httpBody = body; r.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        return r
    }

    private func send<T: Decodable>(_ req: URLRequest, as type: T.Type) async throws -> T {
        let data: Data, resp: URLResponse
        do { (data, resp) = try await session.data(for: req) }
        catch { throw MossError.network((error as NSError).localizedDescription) }
        guard let http = resp as? HTTPURLResponse else { throw MossError.network("no response") }
        if http.statusCode == 401 { throw MossError.wrongToken }
        if http.statusCode >= 400 {
            let detail = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["detail"]
            let text = (detail as? String) ?? (detail.map { "\($0)" }) ?? String(data: data.prefix(200), encoding: .utf8) ?? ""
            if http.statusCode == 400 { throw MossError.blocked(text) }
            throw MossError.http(http.statusCode, text)
        }
        do { return try JSONDecoder().decode(T.self, from: data) }
        catch { throw MossError.server("Unexpected reply from server. Is this a Moss server URL?") }
    }

    public func health() async throws -> HealthInfo {
        try await send(try request("/health"), as: HealthInfo.self)
    }

    public func startJob(_ params: GenerateParams) async throws -> String {
        var p = params; p.wait = false
        let body = try JSONEncoder().encode(p)
        return try await send(try request("/generate", method: "POST", body: body, timeout: 60), as: JobStart.self).job_id
    }

    public func job(_ id: String) async throws -> JobInfo {
        try await send(try request("/jobs/\(id)"), as: JobInfo.self)
    }
}
