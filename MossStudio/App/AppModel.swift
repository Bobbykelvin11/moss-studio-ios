import SwiftUI
import UIKit

@MainActor
final class AppModel: ObservableObject {
    // Connection
    @Published var serverURL: String { didSet { UserDefaults.standard.set(serverURL, forKey: "serverURL") } }
    @Published var token: String { didSet { Keychain.set(token, for: "serverToken") } }
    // Adult content switch (default ON). The minor filter and real-people protections are NOT affected by it.
    @Published var adultContent: Bool { didSet { UserDefaults.standard.set(adultContent, forKey: "adultContent") } }
    @Published var ageConfirmed: Bool { didSet { UserDefaults.standard.set(ageConfirmed, forKey: "ageConfirmed18") } }

    // Generation state
    @Published var isGenerating = false
    @Published var progress: Double = 0
    @Published var statusText = ""
    @Published var errorText: String?
    @Published var latest: [GalleryItem] = []
    @Published var elapsed: Int = 0

    let gallery = GalleryStore()
    private var task: Task<Void, Never>?

    init() {
        let d = UserDefaults.standard
        serverURL = d.string(forKey: "serverURL") ?? ""
        token = Keychain.get("serverToken")
        adultContent = d.object(forKey: "adultContent") as? Bool ?? true
        ageConfirmed = d.bool(forKey: "ageConfirmed18")
    }

    var client: MossClient { MossClient(baseURL: serverURL, token: token) }
    var isConfigured: Bool { !serverURL.trimmingCharacters(in: .whitespaces).isEmpty && !token.isEmpty }

    func cancel() { task?.cancel() }

    func generate(_ params: GenerateParams) {
        guard !isGenerating else { return }
        errorText = nil
        let verdict = ContentGuard.check(params.prompt, params.negative_prompt)
        guard verdict.ok else { errorText = verdict.message; return }
        guard isConfigured else { errorText = MossError.notConfigured.errorDescription; return }
        isGenerating = true; progress = 0; elapsed = 0; statusText = "Sending to your server…"; latest = []
        UIApplication.shared.isIdleTimerDisabled = true
        let client = self.client
        task = Task { [weak self] in
            guard let self else { return }
            let started = Date()
            do {
                let id = try await client.startJob(params)
                var failures = 0
                while !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: 1_500_000_000)
                    self.elapsed = Int(Date().timeIntervalSince(started))
                    do {
                        let job = try await client.job(id)
                        failures = 0
                        switch job.status {
                        case "queued": self.statusText = "Waiting in the server queue…"
                        case "running":
                            self.progress = job.progress ?? 0
                            self.statusText = "Painting… \(Int(self.progress * 100))%"
                        case "done":
                            self.progress = 1
                            self.finish(job: job, params: params)
                            self.endGeneration()
                            return
                        default:
                            throw MossError.server(job.error ?? "The server reported an error.")
                        }
                    } catch let e as MossError where e == .wrongToken { throw e }
                    catch let e as MossError { if case .server = e { throw e }; failures += 1; if failures > 40 { throw e }; self.statusText = "Reconnecting…" }
                    catch { failures += 1; if failures > 40 { throw error } }
                }
                self.errorText = "Cancelled. The server may still finish the image, but it won't be saved."
            } catch {
                self.errorText = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
            self.endGeneration()
        }
    }

    private func endGeneration() {
        isGenerating = false
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private func finish(job: JobInfo, params: GenerateParams) {
        let seed = job.seed ?? params.seed ?? 0
        var saved: [GalleryItem] = []
        for b64 in job.images ?? [] {
            if let data = Data(base64Encoded: b64),
               let item = gallery.add(png: data, prompt: params.prompt, negative: params.negative_prompt, seed: seed,
                                      width: params.width, height: params.height, adult: params.adult) {
                saved.append(item)
            }
        }
        latest = saved
        statusText = saved.isEmpty ? "" : "Done in \(Int(job.seconds ?? 0))s - saved to your gallery."
        if saved.isEmpty { errorText = "The server finished but sent no image." }
    }
}
