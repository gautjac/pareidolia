import SwiftUI

/// The app shell: a three-tab bar — Cacher (capture), Bestiaire (collection), Réglages —
/// styled for the dusk palette. Shows onboarding once on first launch.
struct RootView: View {
    @AppStorage("hasOnboarded") private var hasOnboarded = false
    @State private var tab: Tab = .capture

    enum Tab: Hashable { case capture, bestiary, settings }

    init() {
        // Tint the tab bar for the dusk theme.
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(Theme.surface)
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }

    var body: some View {
        if hasOnboarded {
            TabView(selection: $tab) {
                CaptureView()
                    .tag(Tab.capture)
                    .tabItem { Label("Cacher", systemImage: "eye") }

                BestiaryView()
                    .tag(Tab.bestiary)
                    .tabItem { Label("Bestiaire", systemImage: "books.vertical") }

                SettingsView()
                    .tag(Tab.settings)
                    .tabItem { Label("Réglages", systemImage: "gearshape") }
            }
            .tint(Theme.gold)
        } else {
            OnboardingView { hasOnboarded = true }
                .transition(.opacity)
        }
    }
}
