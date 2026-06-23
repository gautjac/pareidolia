import Foundation
import SwiftData

/// Builds the SwiftData container for the bestiary. Local-first: a plain on-disk store
/// (no CloudKit), matching the brief's "Persistence: SwiftData".
enum BestiaryStore {
    static func makeContainer() -> ModelContainer {
        let schema = Schema([Creature.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            // A corrupt store shouldn't brick the app — fall back to in-memory so the
            // user can still spot creatures this session.
            Log.app.error("SwiftData container failed (\(error.localizedDescription, privacy: .public)); falling back to in-memory.")
            let mem = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            return try! ModelContainer(for: schema, configurations: [mem])
        }
    }
}
