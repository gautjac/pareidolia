import SwiftUI

/// A soft, hand-drawn-feeling marker drawn over a detected creature's box: a wobbly
/// rounded ring (not a clinical rectangle) with a faint gold glow and a small star at the
/// corner — the "I see you" of the app. Tappable to reveal the name/personality.
/// The wobble is deterministic (seeded by index) so a creature's ring is stable frame to
/// frame, and the whole thing respects Reduce Motion (no breathing pulse when reduced).
struct CreatureMarker: View {
    let rect: CGRect
    let index: Int
    let isFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        ZStack(alignment: .topLeading) {
            WobblyRing(seed: index)
                .stroke(
                    Theme.gold.opacity(isFocused ? 0.95 : 0.7),
                    style: StrokeStyle(lineWidth: isFocused ? 3 : 2, lineCap: .round, lineJoin: .round)
                )
                .frame(width: rect.width, height: rect.height)
                .shadow(color: Theme.gold.opacity(isFocused ? 0.55 : 0.3),
                        radius: isFocused ? 14 : 8)
                .scaleEffect(reduceMotion ? 1 : (pulse ? 1.015 : 0.985))
                .position(x: rect.midX, y: rect.midY)

            Image(systemName: "sparkle")
                .font(.system(size: isFocused ? 17 : 13, weight: .bold))
                .foregroundStyle(Theme.gold)
                .shadow(color: Theme.ink.opacity(0.6), radius: 3)
                .position(x: rect.minX + 4, y: rect.minY + 4)
        }
        .allowsHitTesting(false)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

/// A rounded rectangle whose edges wobble slightly, like an ink line drawn by hand.
/// Deterministic per `seed` so the same creature gets the same line every render.
private struct WobblyRing: Shape {
    let seed: Int

    func path(in rect: CGRect) -> Path {
        var rng = SeededGenerator(seed: UInt64(seed) &* 2654435761 &+ 1)
        let corner = min(rect.width, rect.height) * 0.28
        let jitter = min(rect.width, rect.height) * 0.035

        // Eight anchor points around a rounded rect, each nudged a little.
        func j() -> CGFloat { CGFloat(Double(rng.next() % 1000) / 1000.0 - 0.5) * 2 * jitter }

        let r = rect
        let top = r.minY, bottom = r.maxY, left = r.minX, right = r.maxX

        let p1 = CGPoint(x: left + corner + j(), y: top + j())
        let p2 = CGPoint(x: right - corner + j(), y: top + j())
        let c1 = CGPoint(x: right + j(), y: top + j())
        let p3 = CGPoint(x: right + j(), y: top + corner + j())
        let p4 = CGPoint(x: right + j(), y: bottom - corner + j())
        let c2 = CGPoint(x: right + j(), y: bottom + j())
        let p5 = CGPoint(x: right - corner + j(), y: bottom + j())
        let p6 = CGPoint(x: left + corner + j(), y: bottom + j())
        let c3 = CGPoint(x: left + j(), y: bottom + j())
        let p7 = CGPoint(x: left + j(), y: bottom - corner + j())
        let p8 = CGPoint(x: left + j(), y: top + corner + j())
        let c4 = CGPoint(x: left + j(), y: top + j())

        var path = Path()
        path.move(to: p1)
        path.addLine(to: p2)
        path.addQuadCurve(to: p3, control: c1)
        path.addLine(to: p4)
        path.addQuadCurve(to: p5, control: c2)
        path.addLine(to: p6)
        path.addQuadCurve(to: p7, control: c3)
        path.addLine(to: p8)
        path.addQuadCurve(to: p1, control: c4)
        path.closeSubpath()
        return path
    }
}

/// Minimal deterministic PRNG (xorshift) so wobble is reproducible without Foundation's
/// system RNG, keeping each creature's marker stable across redraws.
private struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    init(seed: UInt64) { state = seed == 0 ? 0x9E3779B97F4A7C15 : seed }
    mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }
}
