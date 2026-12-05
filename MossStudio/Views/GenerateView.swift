import SwiftUI

struct GenerateView: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var gallery: GalleryStore
    var openGallery: () -> Void

    @AppStorage("prompt") private var prompt = ""
    @AppStorage("negative") private var negative = ""
    @AppStorage("sizeID") private var sizeID = "square"
    @AppStorage("steps") private var steps = 30.0
    @AppStorage("guidance") private var guidance = 3.0
    @AppStorage("loraScale") private var loraScale = 0.8
    @AppStorage("count") private var count = 1
    @AppStorage("seedText") private var seedText = ""
    @FocusState private var focused: Bool

    private var size: SizePreset { Presets.sizes.first { $0.id == sizeID } ?? Presets.sizes[1] }
    private var canGo: Bool { !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !model.isGenerating }
    private var liveVerdict: ContentGuard.Verdict { ContentGuard.check(prompt, negative) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if !model.isConfigured {
                        Banner(text: "Connect your GPU server first: open the Setup tab to start one, then paste its URL and token in Settings.", kind: .info)
                    }
                    adultCard
                    promptCard
                    sizeCard
                    settingsCard
                    Button {
                        focused = false
                        start()
                    } label: {
                        Label(model.isGenerating ? "Generating…" : "Generate", systemImage: "wand.and.stars")
                    }
                    .buttonStyle(GradientButtonStyle(enabled: canGo)).disabled(!canGo)

                    if model.isGenerating { progressCard }
                    if let e = model.errorText { Banner(text: e) }
                    if !model.latest.isEmpty { resultStrip }
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Moss Studio")
            .toolbar { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { focused = false } } }
        }
    }

    private var adultCard: some View {
        Card {
            Toggle(isOn: $model.adultContent) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Adult content").font(.headline)
                    Text(model.adultContent ? "ON - fully explicit, LoRA at your chosen strength" : "OFF - safe mode: SFW filters on, LoRA off")
                        .font(.footnote).foregroundStyle(Theme.textDim)
                }
            }
            .tint(Theme.accent2)
        }
    }

    private var promptCard: some View {
        Card(title: "Prompt", systemImage: "text.alignleft") {
            ZStack(alignment: .topLeading) {
                TextEditor(text: $prompt)
                    .focused($focused)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 170)
                    .padding(8)
                    .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 12))
                if prompt.isEmpty {
                    Text("Describe a fictional adult, the pose, the place and the light. The more detail the better.")
                        .foregroundStyle(Theme.textDim).padding(.horizontal, 14).padding(.vertical, 16).allowsHitTesting(false)
                }
            }
            if model.adultContent {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.good)
                    Text("Trigger word ").foregroundColor(Theme.textDim) + Text(Presets.triggerWord).bold().foregroundColor(.white) + Text(" is added automatically").foregroundColor(Theme.textDim)
                }.font(.footnote)
            }
            TextField("Negative prompt (optional)", text: $negative, axis: .vertical)
                .focused($focused).lineLimit(1...3)
                .padding(12).background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 12))
            if !prompt.isEmpty && !liveVerdict.ok { Banner(text: liveVerdict.message) }
        }
    }

    private var sizeCard: some View {
        Card(title: "Size", systemImage: "aspectratio") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Presets.sizes) { p in
                        Button { sizeID = p.id } label: {
                            VStack(spacing: 2) {
                                Text(p.name).font(.subheadline.weight(.semibold))
                                Text("\(p.width)×\(p.height)").font(.caption2).opacity(0.8)
                            }
                            .padding(.horizontal, 14).padding(.vertical, 10)
                            .foregroundStyle(.white)
                            .background(sizeID == p.id ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Color.white.opacity(0.08)), in: Capsule())
                        }
                    }
                }
            }
        }
    }

    private var settingsCard: some View {
        Card(title: "Settings", systemImage: "slider.horizontal.3") {
            labeledSlider("Steps", value: $steps, range: 10...60, step: 1, text: "\(Int(steps))")
            labeledSlider("Guidance", value: $guidance, range: 1...8, step: 0.5, text: String(format: "%.1f", guidance))
            labeledSlider("LoRA strength", value: $loraScale, range: 0...1.2, step: 0.05,
                          text: model.adultContent ? String(format: "%.2f", loraScale) : "off").disabled(!model.adultContent)
            Stepper(value: $count, in: 1...4) {
                HStack { Text("Images"); Spacer(); Text("\(count)").foregroundStyle(Theme.textDim) }
            }
            HStack {
                Text("Seed")
                TextField("random", text: $seedText).keyboardType(.numberPad).multilineTextAlignment(.trailing)
                    .padding(8).background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 8))
                Button { seedText = String(Int.random(in: 0...999_999_999)) } label: { Image(systemName: "dice.fill") }
                if !seedText.isEmpty { Button { seedText = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.textDim) } }
            }
            Text("Bigger sizes and more steps look better but take longer on your server.").font(.footnote).foregroundStyle(Theme.textDim)
        }
    }

    private func labeledSlider(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, step: Double, text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack { Text(title); Spacer(); Text(text).foregroundStyle(Theme.textDim).monospacedDigit() }
            Slider(value: value, in: range, step: step).tint(Theme.accent)
        }
    }

    private var progressCard: some View {
        Card {
            ProgressView(value: model.progress).tint(Theme.accent2)
            HStack {
                Text(model.statusText).font(.subheadline)
                Spacer()
                Text("\(model.elapsed)s").font(.subheadline).monospacedDigit().foregroundStyle(Theme.textDim)
            }
            Button("Cancel", role: .destructive) { model.cancel() }.font(.subheadline)
        }
    }

    private var resultStrip: some View {
        Card(title: "Latest", systemImage: "photo") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(model.latest) { item in
                        if let img = gallery.thumbnail(item) {
                            Image(uiImage: img).resizable().scaledToFill().frame(width: 150, height: 150)
                                .clipShape(RoundedRectangle(cornerRadius: 12)).onTapGesture { openGallery() }
                        }
                    }
                }
            }
            Text(model.statusText).font(.footnote).foregroundStyle(Theme.textDim)
        }
    }

    private func start() {
        let seed = Int(seedText.trimmingCharacters(in: .whitespaces))
        var p = GenerateParams(prompt: prompt.trimmingCharacters(in: .whitespacesAndNewlines),
                               negative: negative.trimmingCharacters(in: .whitespacesAndNewlines),
                               steps: Int(steps), guidance: guidance, width: size.width, height: size.height,
                               seed: seed, loraScale: loraScale, count: count, adult: model.adultContent)
        if !model.adultContent { p.lora_scale = 0 }
        model.generate(p)
    }
}
