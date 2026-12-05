import SwiftUI

struct GalleryView: View {
    @EnvironmentObject var gallery: GalleryStore
    private let cols = [GridItem(.adaptive(minimum: 110), spacing: 6)]

    var body: some View {
        NavigationStack {
            Group {
                if gallery.items.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "photo.on.rectangle.angled").font(.system(size: 44)).foregroundStyle(Theme.accent)
                        Text("No images yet").font(.headline)
                        Text("Pictures you create are saved inside the app.").font(.subheadline).foregroundStyle(Theme.textDim)
                    }.frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVGrid(columns: cols, spacing: 6) {
                            ForEach(gallery.items) { item in
                                NavigationLink(value: item.id) {
                                    Color.clear.aspectRatio(1, contentMode: .fit)
                                        .overlay {
                                            if let t = gallery.thumbnail(item) { Image(uiImage: t).resizable().scaledToFill() }
                                        }
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                                .contextMenu { Button("Delete", role: .destructive) { gallery.delete(item) } }
                            }
                        }.padding(8)
                    }
                }
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Gallery")
            .navigationDestination(for: UUID.self) { id in
                if let item = gallery.items.first(where: { $0.id == id }) { ImageDetailView(item: item) }
            }
        }
    }
}

struct ImageDetailView: View {
    let item: GalleryItem
    @EnvironmentObject var gallery: GalleryStore
    @Environment(\.dismiss) private var dismiss
    @State private var saver = PhotoSaver()
    @State private var message: String?
    @State private var confirmDelete = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if let img = gallery.image(item) {
                    Image(uiImage: img).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 14))
                }
                HStack(spacing: 10) {
                    Button { saveToPhotos() } label: { Label("Save", systemImage: "square.and.arrow.down").frame(maxWidth: .infinity) }
                        .buttonStyle(.borderedProminent)
                    ShareLink(item: gallery.imageURL(item)) { Label("Share", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity) }
                        .buttonStyle(.bordered)
                    Button(role: .destructive) { confirmDelete = true } label: { Label("Delete", systemImage: "trash").frame(maxWidth: .infinity) }
                        .buttonStyle(.bordered)
                }
                .controlSize(.large)
                if let message { Banner(text: message, kind: message.hasPrefix("Saved") ? .success : .error) }
                Card(title: "Details", systemImage: "info.circle") {
                    Text(item.prompt).font(.subheadline).textSelection(.enabled)
                    if !item.negative.isEmpty { Text("Negative: \(item.negative)").font(.footnote).foregroundStyle(Theme.textDim) }
                    Text("Seed \(item.seed) · \(item.width)×\(item.height) · \(item.adult ? "Adult" : "Safe mode") · \(item.date.formatted(date: .abbreviated, time: .shortened))")
                        .font(.footnote).foregroundStyle(Theme.textDim)
                    Button("Copy prompt") { UIPasteboard.general.string = item.prompt }.font(.footnote)
                }
            }.padding(14)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Delete this image?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { gallery.delete(item); dismiss() }
        }
    }

    private func saveToPhotos() {
        guard let img = gallery.image(item) else { return }
        saver.save(img) { err in
            message = err == nil ? "Saved to Photos." : "Couldn't save: allow Photos access for Moss Studio in iOS Settings."
        }
    }
}
