import SwiftUI
import SwiftData

/// Le Bestiaire — a softly-lit gallery of every creature the user has collected. A
/// two-column grid of illustrated cards, newest first; tap one to open its detail.
struct BestiaryView: View {
    @Query(sort: \Creature.foundAt, order: .reverse) private var creatures: [Creature]
    @State private var selected: Creature?

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14),
    ]

    var body: some View {
        ZStack {
            Theme.skyGradient.ignoresSafeArea()

            if creatures.isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        header
                        LazyVGrid(columns: columns, spacing: 14) {
                            ForEach(creatures) { creature in
                                BestiaryCard(creature: creature)
                                    .onTapGesture { selected = creature }
                            }
                        }
                    }
                    .padding(20)
                }
            }
        }
        .sheet(item: $selected) { creature in
            CreatureDetailView(creature: creature)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Le Bestiaire")
                .font(Theme.display(30, weight: .semibold))
                .foregroundStyle(Theme.parchment)
            Text(creatures.count == 1
                 ? "1 créature débusquée."
                 : "\(creatures.count) créatures débusquées.")
                .font(Theme.body(14))
                .foregroundStyle(Theme.parchmentDim)
        }
        .padding(.top, 6)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "sparkles")
                .font(.system(size: 44))
                .foregroundStyle(Theme.gold.opacity(0.8))
            Text("Ton bestiaire est encore vide")
                .font(Theme.display(22, weight: .medium))
                .foregroundStyle(Theme.parchment)
                .multilineTextAlignment(.center)
            Text("Vise une texture dans l'onglet « Cacher » et ajoute les créatures que tu débusques.")
                .font(Theme.body(15))
                .foregroundStyle(Theme.parchmentDim)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)
        }
    }
}

/// One card in the bestiary grid: the cropped portrait, a gold ring, the name, the date.
struct BestiaryCard: View {
    let creature: Creature

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                if let ui = UIImage(data: creature.cropData) {
                    Image(uiImage: ui)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 150)
                        .clipped()
                } else {
                    Rectangle().fill(Theme.ink).frame(height: 150)
                }
            }
            .overlay(
                LinearGradient(colors: [.clear, Theme.surface.opacity(0.6)],
                               startPoint: .center, endPoint: .bottom)
            )

            VStack(alignment: .leading, spacing: 4) {
                Text(creature.name)
                    .font(Theme.display(16, weight: .semibold))
                    .foregroundStyle(Theme.gold)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text(creature.foundAt.formatted(date: .abbreviated, time: .omitted))
                    .font(Theme.body(11))
                    .foregroundStyle(Theme.parchmentDim)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardCorner, style: .continuous))
        .cardSurface()
    }
}
