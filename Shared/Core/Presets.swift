import Foundation

public struct SizePreset: Identifiable, Hashable {
    public let id: String
    public let name: String
    public let width: Int
    public let height: Int
    public var label: String { "\(name)  \(width)×\(height)" }
}

public enum Presets {
    public static let triggerWord = "moss_xvstyle"
    public static let sizes: [SizePreset] = [
        .init(id: "small", name: "Small (fast)", width: 768, height: 768),
        .init(id: "square", name: "Square", width: 1024, height: 1024),
        .init(id: "portrait", name: "Portrait", width: 832, height: 1216),
        .init(id: "landscape", name: "Landscape", width: 1216, height: 832),
        .init(id: "wide", name: "Wide", width: 1344, height: 768),
    ]
}
