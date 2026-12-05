import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var gallery: GalleryStore
    @State private var testing = false
    @State private var result: (text: String, kind: Banner.Kind)?
    @State private var confirmClear = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle(isOn: $model.adultContent) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Adult content")
                            Text(model.adultContent ? "ON: fully explicit, no extra filtering" : "OFF: safe mode, SFW filters added, LoRA off")
                                .font(.footnote).foregroundStyle(Theme.textDim)
                        }
                    }.tint(Theme.accent2)
                } header: { Text("Content") } footer: {
                    Text("Always on, whatever this switch says: no minors or under-18 wording, no real people or celebrities, and no photo uploads or face tools.")
                }

                Section {
                    TextField("https://your-server.trycloudflare.com", text: $model.serverURL)
                        .textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.URL)
                        .onChange(of: model.serverURL) { newValue in
                            if newValue.contains("|") || newValue.hasPrefix("moss://") {   // one-tap code from the server screen
                                let c = ConnectionString.parse(newValue)
                                model.serverURL = c.url
                                if let t = c.token { model.token = t }
                            }
                        }
                    SecureField("Token (stored in the Keychain)", text: $model.token)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                    Button {
                        if let s = UIPasteboard.general.string {
                            let c = ConnectionString.parse(s)
                            if !c.url.isEmpty { model.serverURL = c.url }
                            if let t = c.token { model.token = t } else if !s.contains("://") && !s.contains(" ") { model.token = s.trimmingCharacters(in: .whitespacesAndNewlines) }
                        }
                    } label: { Label("Paste from clipboard", systemImage: "doc.on.clipboard") }
                    Button { Task { await test() } } label: {
                        HStack {
                            Label("Test connection", systemImage: "bolt.horizontal.circle")
                            if testing { Spacer(); ProgressView() }
                        }
                    }.disabled(testing)
                    if let r = result { Banner(text: r.text, kind: r.kind).listRowInsets(EdgeInsets()).listRowBackground(Color.clear) }
                } header: { Text("Your GPU server") } footer: {
                    Text("Tip: the server prints a one-tap code like URL|TOKEN. Copy it, then tap Paste from clipboard. Free tunnel addresses change every time the server restarts.")
                }

                Section("Gallery") {
                    Button("Delete all images", role: .destructive) { confirmClear = true }.disabled(gallery.items.isEmpty)
                }
                Section("About") {
                    LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")
                    LabeledContent("Model", value: "MOSS-Image-SFT + moss_xvstyle LoRA")
                    Text("Images are made on your own server. Nothing is generated on this phone. For adults 18+ only.").font(.footnote).foregroundStyle(Theme.textDim)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Settings")
            .confirmationDialog("Delete every image in the gallery?", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Delete all", role: .destructive) { gallery.deleteAll() }
            }
        }
    }

    private func test() async {
        testing = true; result = nil
        defer { testing = false }
        do {
            let h = try await model.client.health()
            if h.auth != true { result = ("Server found, but it did not confirm your token.", .error); return }
            if let e = h.error { result = ("Server is up but the model failed to load: \(e)", .error); return }
            let hw = [h.gpu, h.vram_gb.map { String(format: "%.0f GB", $0) }, h.mode].compactMap { $0 }.joined(separator: " · ")
            result = h.loaded ? ("Connected. Model ready. \(hw)", .success)
                              : ("Connected. The model is still loading (first start downloads 27 GB, 5-20 min). Try again shortly. \(hw)", .info)
        } catch {
            result = ((error as? LocalizedError)?.errorDescription ?? error.localizedDescription, .error)
        }
    }
}
