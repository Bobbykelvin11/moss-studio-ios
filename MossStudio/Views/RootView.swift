import SwiftUI

struct RootView: View {
    @EnvironmentObject var model: AppModel
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            GenerateView(openGallery: { tab = 1 })
                .tabItem { Label("Create", systemImage: "sparkles") }.tag(0)
            GalleryView()
                .tabItem { Label("Gallery", systemImage: "photo.on.rectangle.angled") }.tag(1)
            SetupGuideView()
                .tabItem { Label("Setup", systemImage: "server.rack") }.tag(2)
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }.tag(3)
        }
        .fullScreenCover(isPresented: .constant(!model.ageConfirmed)) { AgeGateView() }
    }
}

struct AgeGateView: View {
    @EnvironmentObject var model: AppModel
    @State private var agreed = false
    @State private var under18 = false

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            VStack(spacing: 22) {
                Spacer()
                ZStack {
                    Circle().fill(Theme.gradient).frame(width: 96, height: 96)
                    Text("18+").font(.system(size: 34, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                }
                Text("Moss Studio is for adults").font(.title.bold()).foregroundStyle(.white)
                Text("This app can create explicit images of fictional adults. You must be 18 or older, and it is only legal to use where you live if adult content is lawful.")
                    .multilineTextAlignment(.center).foregroundStyle(Theme.textDim).padding(.horizontal)
                VStack(alignment: .leading, spacing: 8) {
                    Label("Never anyone under 18, in any form", systemImage: "nosign")
                    Label("Never real people or celebrities", systemImage: "person.crop.circle.badge.xmark")
                    Label("No photo uploads or face tools exist", systemImage: "photo.badge.exclamationmark")
                }
                .font(.subheadline).foregroundStyle(.white.opacity(0.85)).padding(.horizontal, 28)
                Toggle("I understand and agree", isOn: $agreed).padding(.horizontal, 28).tint(Theme.accent)
                if under18 {
                    Banner(text: "Sorry, Moss Studio is not for you. Please close the app and delete it.").padding(.horizontal)
                }
                Spacer()
                VStack(spacing: 12) {
                    Button("I am 18 or older - Continue") { model.ageConfirmed = true }
                        .buttonStyle(GradientButtonStyle(enabled: agreed)).disabled(!agreed)
                    Button("I am under 18") { under18 = true }.foregroundStyle(Theme.textDim)
                }
                .padding(.horizontal, 24).padding(.bottom, 24)
            }
        }
        .interactiveDismissDisabled()
    }
}
