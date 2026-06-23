import SwiftUI
import SwiftData

@main
struct PareidoliaApp: App {
    private let container = BestiaryStore.makeContainer()

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)   // the app lives at dusk
                .tint(Theme.gold)
        }
        .modelContainer(container)
    }
}
