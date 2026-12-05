import SwiftUI

@main
struct MossStudioApp: App {
    @StateObject private var model = AppModel()

    init() {
        let tab = UITabBarAppearance()
        tab.configureWithOpaqueBackground()
        tab.backgroundColor = UIColor(Theme.card)
        UITabBar.appearance().standardAppearance = tab
        UITabBar.appearance().scrollEdgeAppearance = tab
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environmentObject(model.gallery)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
        }
    }
}
