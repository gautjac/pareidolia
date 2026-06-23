import SwiftUI
import SwiftData

/// A single creature's page: the scene it was found in (with its marker re-drawn in
/// context), its name and personality, where and when it was spotted, and an editable note.
struct CreatureDetailView: View {
    @Bindable var creature: Creature
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var place: String = ""
    @State private var note: String = ""
    @State private var showDeleteConfirm = false

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.skyGradient.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 20) {
                        sceneInContext
                        VStack(spacing: 10) {
                            Text(creature.name)
                                .font(Theme.display(26, weight: .semibold))
                                .foregroundStyle(Theme.gold)
                                .multilineTextAlignment(.center)
                            Text(creature.personality)
                                .font(Theme.body(16))
                                .foregroundStyle(Theme.parchment)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.horizontal, 8)

                        metaRow

                        field(title: "Où ?", placeholder: "Sur l'écorce du vieux chêne…", text: $place)
                        field(title: "Note", placeholder: "Une pensée à garder…", text: $note, lines: 3)
                    }
                    .padding(20)
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Fermer") { saveEdits(); dismiss() }
                        .foregroundStyle(Theme.parchment)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) { showDeleteConfirm = true } label: {
                        Image(systemName: "trash")
                    }
                    .tint(Theme.rose)
                }
            }
            .toolbarBackground(Theme.surface, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .onAppear {
            place = creature.place ?? ""
            note = creature.note ?? ""
        }
        .confirmationDialog("Relâcher cette créature ?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Relâcher", role: .destructive) {
                modelContext.delete(creature)
                try? modelContext.save()
                dismiss()
            }
            Button("Annuler", role: .cancel) {}
        } message: {
            Text("Elle quittera ton bestiaire pour toujours.")
        }
    }

    private var sceneInContext: some View {
        GeometryReader { geo in
            if let ui = UIImage(data: creature.sceneData) {
                let fit = fittedRect(image: ui.size, in: geo.size)
                ZStack(alignment: .topLeading) {
                    Image(uiImage: ui)
                        .resizable()
                        .scaledToFit()
                        .frame(width: geo.size.width, height: geo.size.height)
                    let r = creature.box.rect(in: fit.size).offsetBy(dx: fit.origin.x, dy: fit.origin.y)
                    CreatureMarker(rect: r, index: 0, isFocused: true)
                }
            }
        }
        .frame(height: 260)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardCorner, style: .continuous))
        .cardSurface()
    }

    private var metaRow: some View {
        HStack {
            Label(creature.foundAt.formatted(date: .long, time: .shortened),
                  systemImage: "calendar")
                .font(Theme.body(13))
                .foregroundStyle(Theme.parchmentDim)
            Spacer()
        }
    }

    private func field(title: String, placeholder: String, text: Binding<String>, lines: Int = 1) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(Theme.body(13, weight: .semibold))
                .foregroundStyle(Theme.parchmentDim)
            TextField(placeholder, text: text, axis: .vertical)
                .lineLimit(lines, reservesSpace: lines > 1)
                .font(Theme.body(15))
                .foregroundStyle(Theme.parchment)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Theme.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Theme.mist, lineWidth: 1)
                )
        }
    }

    private func saveEdits() {
        let trimmedPlace = place.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        creature.place = trimmedPlace.isEmpty ? nil : trimmedPlace
        creature.note = trimmedNote.isEmpty ? nil : trimmedNote
        try? modelContext.save()
    }

    private func fittedRect(image: CGSize, in container: CGSize) -> CGRect {
        guard image.width > 0, image.height > 0 else { return CGRect(origin: .zero, size: container) }
        let scale = min(container.width / image.width, container.height / image.height)
        let w = image.width * scale
        let h = image.height * scale
        return CGRect(x: (container.width - w) / 2, y: (container.height - h) / 2, width: w, height: h)
    }
}
