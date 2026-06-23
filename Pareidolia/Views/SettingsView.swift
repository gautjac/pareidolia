import SwiftUI

/// Réglages — where the user pastes their own Anthropic API key (stored in the Keychain),
/// plus a little about-the-app text. The key never leaves the device except as the
/// `x-api-key` header on the vision calls the user explicitly makes.
struct SettingsView: View {
    @State private var apiKeyField = ""
    @State private var hasStoredKey = Keychain.hasAPIKey
    @State private var savedFlash = false

    var body: some View {
        ZStack {
            Theme.skyGradient.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("Réglages")
                        .font(Theme.display(30, weight: .semibold))
                        .foregroundStyle(Theme.parchment)
                        .padding(.top, 6)

                    keySection
                    aboutSection
                }
                .padding(20)
            }
        }
    }

    private var keySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Clé API Anthropic")
                .font(Theme.body(16, weight: .semibold))
                .foregroundStyle(Theme.parchment)
            Text("Pareidolia utilise ta propre clé Anthropic pour réveiller l'œil. Elle reste sur ton appareil, dans le trousseau — jamais partagée.")
                .font(Theme.body(14))
                .foregroundStyle(Theme.parchmentDim)
                .fixedSize(horizontal: false, vertical: true)

            SecureField(hasStoredKey ? "••••••••••••••••" : "sk-ant-…", text: $apiKeyField)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(Theme.body(15))
                .foregroundStyle(Theme.parchment)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Theme.mist, lineWidth: 1)
                )

            HStack(spacing: 12) {
                Button {
                    saveKey()
                } label: {
                    Text(savedFlash ? "Enregistrée ✓" : "Enregistrer")
                        .font(Theme.body(15, weight: .semibold))
                        .padding(.horizontal, 20).padding(.vertical, 11)
                }
                .buttonStyle(PrimaryButton())
                .disabled(apiKeyField.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if hasStoredKey {
                    Button(role: .destructive) {
                        Keychain.deleteAPIKey()
                        apiKeyField = ""
                        hasStoredKey = false
                    } label: {
                        Text("Effacer")
                            .font(Theme.body(15, weight: .semibold))
                            .padding(.horizontal, 18).padding(.vertical, 11)
                    }
                    .buttonStyle(SecondaryButton())
                    .tint(Theme.rose)
                }
            }

            if hasStoredKey {
                Label("Une clé est en place.", systemImage: "key.fill")
                    .font(Theme.body(13))
                    .foregroundStyle(Theme.gold)
            }
        }
        .padding(18)
        .cardSurface()
    }

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("À propos")
                .font(Theme.body(16, weight: .semibold))
                .foregroundStyle(Theme.parchment)
            Text("La paréidolie, c'est le don humain de voir des visages et des bêtes dans les nuages, l'écorce, les taches, le marbre. Pareidolia en fait un bestiaire à collectionner : vise une texture, et l'œil te montre qui s'y cache.")
                .font(Theme.body(14))
                .foregroundStyle(Theme.parchmentDim)
                .fixedSize(horizontal: false, vertical: true)
            Text("Atelier · Pareidolia v1.0")
                .font(Theme.body(12))
                .foregroundStyle(Theme.parchmentDim.opacity(0.7))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
    }

    private func saveKey() {
        guard Keychain.setAPIKey(apiKeyField) else { return }
        apiKeyField = ""
        hasStoredKey = Keychain.hasAPIKey
        withAnimation { savedFlash = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            withAnimation { savedFlash = false }
        }
    }
}
