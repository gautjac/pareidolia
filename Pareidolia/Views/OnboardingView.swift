import SwiftUI

/// A light, skippable onboarding: three storybook pages explaining pareidolia and what the
/// app does, ending with a place to paste the API key (or skip to settings later).
struct OnboardingView: View {
    var onFinish: () -> Void
    @State private var page = 0
    @State private var apiKeyField = ""

    private let pages: [(symbol: String, title: String, body: String)] = [
        ("cloud.sun",
         "Tu l'as déjà fait",
         "Voir un dragon dans un nuage, un visage dans le bois. Ça s'appelle la paréidolie — le don de reconnaître des êtres dans le hasard des textures."),
        ("eye",
         "L'œil de Pareidolia",
         "Vise une texture — nuage, écorce, tache, gravier — et l'œil cherche les visages et les créatures qui s'y cachent, puis les entoure pour toi."),
        ("books.vertical",
         "Le Bestiaire",
         "Garde celles que tu aimes : chaque créature rejoint ton bestiaire illustré, avec son nom, son caractère et le jour où tu l'as débusquée."),
    ]

    var body: some View {
        ZStack {
            Theme.skyGradient.ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer()
                if page < pages.count {
                    storyPage(pages[page])
                        .transition(.opacity.combined(with: .move(edge: .trailing)))
                        .id(page)
                } else {
                    keyPage
                        .transition(.opacity)
                }
                Spacer()
                controls
            }
            .padding(28)
        }
    }

    private func storyPage(_ p: (symbol: String, title: String, body: String)) -> some View {
        VStack(spacing: 22) {
            Image(systemName: p.symbol)
                .font(.system(size: 60, weight: .light))
                .foregroundStyle(Theme.gold)
                .shadow(color: Theme.gold.opacity(0.4), radius: 18)
            Text(p.title)
                .font(Theme.display(30, weight: .semibold))
                .foregroundStyle(Theme.parchment)
                .multilineTextAlignment(.center)
            Text(p.body)
                .font(Theme.body(17))
                .foregroundStyle(Theme.parchmentDim)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 8)
        }
    }

    private var keyPage: some View {
        VStack(spacing: 18) {
            Image(systemName: "key.fill")
                .font(.system(size: 50, weight: .light))
                .foregroundStyle(Theme.gold)
            Text("Une dernière chose")
                .font(Theme.display(28, weight: .semibold))
                .foregroundStyle(Theme.parchment)
            Text("Pareidolia utilise ta propre clé Anthropic. Colle-la ici (ou plus tard dans les Réglages). Elle reste sur ton appareil.")
                .font(Theme.body(15))
                .foregroundStyle(Theme.parchmentDim)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            SecureField("sk-ant-…", text: $apiKeyField)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(Theme.body(15))
                .foregroundStyle(Theme.parchment)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.surface))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.mist, lineWidth: 1))
        }
    }

    private var controls: some View {
        VStack(spacing: 16) {
            // Page dots
            HStack(spacing: 8) {
                ForEach(0...pages.count, id: \.self) { i in
                    Circle()
                        .fill(i == page ? Theme.gold : Theme.parchmentDim.opacity(0.4))
                        .frame(width: 7, height: 7)
                }
            }

            Button {
                advance()
            } label: {
                Text(page < pages.count ? "Suivant" : "Commencer")
                    .font(Theme.body(16, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
            }
            .buttonStyle(PrimaryButton())

            if page < pages.count {
                Button("Passer") { jumpToKey() }
                    .font(Theme.body(14))
                    .foregroundStyle(Theme.parchmentDim)
            }
        }
    }

    private func advance() {
        if page < pages.count {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { page += 1 }
        } else {
            finish()
        }
    }

    private func jumpToKey() {
        withAnimation { page = pages.count }
    }

    private func finish() {
        let trimmed = apiKeyField.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { Keychain.setAPIKey(trimmed) }
        onFinish()
    }
}
