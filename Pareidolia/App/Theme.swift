import SwiftUI

/// Pareidolia's visual identity: a dreamy, storybook palette for an app about looking
/// closely at the world. Deep dusk-violet grounds, warm parchment paper, a moonlit gold
/// accent for the moment of recognition. Type pairs a humanist serif (New York, via
/// `.serif` design) for the wondrous headings against a clean rounded sans for the body.
enum Theme {
    // MARK: Palette

    /// The night-sky ground — a deep, slightly violet ink, never pure black.
    static let ink = Color(red: 0.086, green: 0.078, blue: 0.137)        // #161423
    /// A softer raised surface for cards floating on the ground.
    static let surface = Color(red: 0.137, green: 0.125, blue: 0.204)    // #232034
    /// Warm parchment for text and paper-like fields.
    static let parchment = Color(red: 0.953, green: 0.929, blue: 0.871)  // #F3EDDE
    /// Muted parchment for secondary text.
    static let parchmentDim = Color(red: 0.953, green: 0.929, blue: 0.871).opacity(0.62)
    /// The moonlit gold of recognition — the marker, the accent, the spark.
    static let gold = Color(red: 0.929, green: 0.776, blue: 0.435)       // #EDC66F
    /// A cool dusk-rose secondary accent for warmth against the gold.
    static let rose = Color(red: 0.886, green: 0.561, blue: 0.557)       // #E28F8E
    /// A faint star-mist for borders and dividers.
    static let mist = Color(red: 0.953, green: 0.929, blue: 0.871).opacity(0.14)

    /// Dusk gradient used behind the whole app — a sky settling into night.
    static let skyGradient = LinearGradient(
        colors: [
            Color(red: 0.149, green: 0.110, blue: 0.196),   // dusk violet
            Color(red: 0.086, green: 0.078, blue: 0.137),   // deep ink
            Color(red: 0.063, green: 0.063, blue: 0.110),   // near-night
        ],
        startPoint: .top,
        endPoint: .bottom
    )

    // MARK: Type

    /// Wondrous serif display — for the app name, screen titles, creature names.
    static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    /// Clean rounded body — for prose, labels, controls.
    static func body(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    // MARK: Metrics

    static let corner: CGFloat = 22
    static let cardCorner: CGFloat = 18
}

/// A reusable parchment card surface with a soft glow.
struct CardSurface: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: Theme.cardCorner, style: .continuous)
                    .fill(Theme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cardCorner, style: .continuous)
                    .strokeBorder(Theme.mist, lineWidth: 1)
            )
    }
}

extension View {
    func cardSurface() -> some View { modifier(CardSurface()) }
}
