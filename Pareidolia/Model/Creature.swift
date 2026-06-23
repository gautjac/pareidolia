import Foundation
import SwiftData

/// A creature the user collected into their bestiary. Each card keeps the cropped image of
/// where the creature lives, plus the full frame it was found in (so detail views can show
/// the creature in context), its name, personality, the normalized box, when and optionally
/// where it was spotted, and an optional personal note.
@Model
final class Creature {
    /// Stable identity.
    @Attribute(.unique) var id: UUID
    var name: String
    var personality: String
    /// A tight JPEG crop of just the creature's region — the card's portrait.
    @Attribute(.externalStorage) var cropData: Data
    /// The full frame the creature was found in (for the detail view's "in context").
    @Attribute(.externalStorage) var sceneData: Data
    /// The normalized box within the full frame, stored as four doubles.
    var boxX: Double
    var boxY: Double
    var boxW: Double
    var boxH: Double
    var foundAt: Date
    /// Optional free-text place ("Sur le mur de la grange", "Nuage au-dessus du fleuve").
    var place: String?
    /// Optional personal note.
    var note: String?

    init(name: String,
         personality: String,
         cropData: Data,
         sceneData: Data,
         box: NormalizedRect,
         foundAt: Date = .now,
         place: String? = nil,
         note: String? = nil) {
        self.id = UUID()
        self.name = name
        self.personality = personality
        self.cropData = cropData
        self.sceneData = sceneData
        self.boxX = box.x
        self.boxY = box.y
        self.boxW = box.w
        self.boxH = box.h
        self.foundAt = foundAt
        self.place = place
        self.note = note
    }

    var box: NormalizedRect {
        NormalizedRect(x: boxX, y: boxY, w: boxW, h: boxH)
    }
}
