import SwiftUI
import UIKit

struct GalleryItem: Codable, Identifiable, Equatable {
    var id: UUID
    var prompt: String
    var negative: String
    var seed: Int
    var width: Int
    var height: Int
    var date: Date
    var adult: Bool
}

@MainActor
final class GalleryStore: ObservableObject {
    @Published private(set) var items: [GalleryItem] = []

    private let dir: URL = {
        let d = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Gallery", isDirectory: true)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }()
    private var indexURL: URL { dir.appendingPathComponent("index.json") }

    init() { load() }

    func imageURL(_ item: GalleryItem) -> URL { dir.appendingPathComponent("\(item.id.uuidString).png") }
    private func thumbURL(_ item: GalleryItem) -> URL { dir.appendingPathComponent("\(item.id.uuidString)_t.jpg") }

    func image(_ item: GalleryItem) -> UIImage? { UIImage(contentsOfFile: imageURL(item).path) }
    func thumbnail(_ item: GalleryItem) -> UIImage? { UIImage(contentsOfFile: thumbURL(item).path) ?? image(item) }

    @discardableResult
    func add(png: Data, prompt: String, negative: String, seed: Int, width: Int, height: Int, adult: Bool) -> GalleryItem? {
        guard let img = UIImage(data: png) else { return nil }
        let item = GalleryItem(id: UUID(), prompt: prompt, negative: negative, seed: seed, width: width, height: height, date: Date(), adult: adult)
        do { try png.write(to: imageURL(item), options: .atomic) } catch { return nil }
        let side: CGFloat = 480
        let scale = min(1, side / max(img.size.width, img.size.height))
        let size = CGSize(width: img.size.width * scale, height: img.size.height * scale)
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        let thumb = UIGraphicsImageRenderer(size: size, format: format).image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
        try? thumb.jpegData(compressionQuality: 0.8)?.write(to: thumbURL(item), options: .atomic)
        items.insert(item, at: 0)
        save()
        return item
    }

    func delete(_ item: GalleryItem) {
        try? FileManager.default.removeItem(at: imageURL(item))
        try? FileManager.default.removeItem(at: thumbURL(item))
        items.removeAll { $0.id == item.id }
        save()
    }

    func deleteAll() { for i in items { delete(i) } }

    private func load() {
        guard let data = try? Data(contentsOf: indexURL), let list = try? JSONDecoder().decode([GalleryItem].self, from: data) else { return }
        items = list.filter { FileManager.default.fileExists(atPath: imageURL($0).path) }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) { try? data.write(to: indexURL, options: .atomic) }
    }
}

final class PhotoSaver: NSObject {
    private var done: ((Error?) -> Void)?
    func save(_ image: UIImage, completion: @escaping (Error?) -> Void) {
        done = completion
        UIImageWriteToSavedPhotosAlbum(image, self, #selector(finished(_:didFinishSavingWithError:contextInfo:)), nil)
    }
    @objc private func finished(_ image: UIImage, didFinishSavingWithError error: Error?, contextInfo: UnsafeRawPointer) {
        done?(error)
    }
}
