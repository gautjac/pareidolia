import SwiftUI
import SwiftData
import UIKit

/// The heart of Pareidolia: point the camera (or pick a photo) at a texture, send it to
/// Claude's eye, and watch the hidden creatures get circled. Tap a circle to meet the
/// creature; add the ones you like to your bestiary.
struct CaptureView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var camera = CameraController()
    @State private var phase: Phase = .live
    @State private var showPicker = false
    @State private var captured: UIImage?
    @State private var spottings: [Spotting] = []
    @State private var focused: Spotting.ID?
    @State private var saved: Set<Spotting.ID> = []
    @State private var errorText: String?

    private let vision = PareidoliaVision()

    enum Phase: Equatable {
        case live          // camera preview, ready to shoot
        case reading       // sent to Claude, awaiting the eye
        case revealed      // image + markers shown
    }

    var body: some View {
        ZStack {
            Theme.skyGradient.ignoresSafeArea()

            switch phase {
            case .live:
                liveLayer
            case .reading:
                readingLayer
            case .revealed:
                revealedLayer
            }
        }
        .task { await camera.prepare() }
        .onDisappear { camera.stop() }
        .sheet(isPresented: $showPicker) {
            PhotoPicker { image in
                Task { await examine(ImageWork.upright(image)) }
            }
            .ignoresSafeArea()
        }
        .alert("Hmm…", isPresented: .init(
            get: { errorText != nil },
            set: { if !$0 { errorText = nil } }
        )) {
            Button("D'accord", role: .cancel) { errorText = nil }
        } message: {
            Text(errorText ?? "")
        }
    }

    // MARK: Live camera

    private var liveLayer: some View {
        ZStack {
            switch camera.status {
            case .ready:
                CameraPreview(session: camera.session)
                    .ignoresSafeArea()
                    .overlay(viewfinderVignette)
            case .denied:
                permissionPrompt(
                    icon: "camera.metering.none",
                    title: "L'œil a besoin de la caméra",
                    body: "Autorise la caméra dans Réglages pour débusquer les créatures en direct — ou choisis une photo existante."
                )
            case .failed:
                permissionPrompt(
                    icon: "exclamationmark.triangle",
                    title: "Caméra indisponible",
                    body: "Impossible d'ouvrir la caméra ici. Choisis plutôt une photo."
                )
            case .idle:
                ProgressView().tint(Theme.gold)
            }

            VStack {
                header
                Spacer()
                liveControls
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 28)
        }
    }

    private var header: some View {
        VStack(spacing: 4) {
            Text("Qu'est-ce qui se cache ?")
                .font(Theme.display(26, weight: .semibold))
                .foregroundStyle(Theme.parchment)
            Text("Vise une texture — nuage, écorce, tache, pierre.")
                .font(Theme.body(14))
                .foregroundStyle(Theme.parchmentDim)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
        .shadow(color: Theme.ink.opacity(0.7), radius: 6)
    }

    private var liveControls: some View {
        HStack(spacing: 26) {
            // Photo library
            roundButton(system: "photo.on.rectangle.angled", size: 54) {
                showPicker = true
            }

            // Shutter
            Button {
                Task { await shoot() }
            } label: {
                ZStack {
                    Circle().fill(Theme.parchment).frame(width: 74, height: 74)
                    Circle().strokeBorder(Theme.gold, lineWidth: 4).frame(width: 84, height: 84)
                    Image(systemName: "eye")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                }
            }
            .disabled(camera.status != .ready)
            .opacity(camera.status == .ready ? 1 : 0.4)

            // Spacer button (symmetry) — a gentle hint
            roundButton(system: "wand.and.stars", size: 54) {
                showPicker = true
            }
            .opacity(0.0001) // invisible placeholder to balance the row
            .accessibilityHidden(true)
        }
    }

    private var viewfinderVignette: some View {
        RadialGradient(
            colors: [.clear, Theme.ink.opacity(0.45)],
            center: .center, startRadius: 120, endRadius: 460
        )
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    // MARK: Reading (awaiting Claude)

    private var readingLayer: some View {
        ZStack {
            if let captured {
                Image(uiImage: captured)
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
                    .overlay(Theme.ink.opacity(0.55))
                    .blur(radius: 2)
            }
            VStack(spacing: 18) {
                ShimmerEye()
                Text("L'œil regarde…")
                    .font(Theme.display(22, weight: .medium))
                    .foregroundStyle(Theme.parchment)
                Text("On cherche les visages cachés dans la texture.")
                    .font(Theme.body(14))
                    .foregroundStyle(Theme.parchmentDim)
            }
            .padding(28)
        }
    }

    // MARK: Revealed (image + markers)

    private var revealedLayer: some View {
        VStack(spacing: 0) {
            if let captured {
                GeometryReader { geo in
                    let fit = fittedRect(image: captured.size, in: geo.size)
                    ZStack(alignment: .topLeading) {
                        Image(uiImage: captured)
                            .resizable()
                            .scaledToFit()
                            .frame(width: geo.size.width, height: geo.size.height)

                        ForEach(Array(spottings.enumerated()), id: \.element.id) { idx, s in
                            let r = s.box.rect(in: fit.size).offsetBy(dx: fit.origin.x, dy: fit.origin.y)
                            CreatureMarker(rect: r, index: idx, isFocused: focused == s.id)
                            // A transparent tap target over the box.
                            Color.clear
                                .contentShape(Rectangle())
                                .frame(width: r.width, height: r.height)
                                .position(x: r.midX, y: r.midY)
                                .onTapGesture {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                        focused = (focused == s.id) ? nil : s.id
                                    }
                                }
                        }
                    }
                }
            }

            revealPanel
        }
        .background(Theme.ink.ignoresSafeArea())
    }

    private var revealPanel: some View {
        VStack(spacing: 14) {
            if spottings.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "moon.zzz")
                        .font(.system(size: 30))
                        .foregroundStyle(Theme.parchmentDim)
                    Text("Rien ne se cache ici…")
                        .font(Theme.display(20, weight: .medium))
                        .foregroundStyle(Theme.parchment)
                    Text("Essaie une autre texture.")
                        .font(Theme.body(14))
                        .foregroundStyle(Theme.parchmentDim)
                }
                .padding(.top, 6)
            } else if let s = focusedSpotting {
                creatureCard(s)
            } else {
                Text(spottings.count == 1
                     ? "1 créature débusquée. Touche le cercle pour la rencontrer."
                     : "\(spottings.count) créatures débusquées. Touche un cercle pour les rencontrer.")
                    .font(Theme.body(15, weight: .medium))
                    .foregroundStyle(Theme.parchment)
                    .multilineTextAlignment(.center)
                    .padding(.top, 6)
            }

            HStack(spacing: 14) {
                Button {
                    reset()
                } label: {
                    Label("Recommencer", systemImage: "arrow.counterclockwise")
                        .font(Theme.body(15, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                }
                .buttonStyle(SecondaryButton())
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(Theme.surface.ignoresSafeArea(edges: .bottom))
    }

    private func creatureCard(_ s: Spotting) -> some View {
        VStack(spacing: 12) {
            Text(s.name)
                .font(Theme.display(22, weight: .semibold))
                .foregroundStyle(Theme.gold)
                .multilineTextAlignment(.center)
            Text(s.personality)
                .font(Theme.body(15))
                .foregroundStyle(Theme.parchment)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            if saved.contains(s.id) {
                Label("Dans ton bestiaire", systemImage: "checkmark.seal.fill")
                    .font(Theme.body(14, weight: .semibold))
                    .foregroundStyle(Theme.gold)
            } else {
                Button {
                    save(s)
                } label: {
                    Label("Ajouter au bestiaire", systemImage: "plus.circle.fill")
                        .font(Theme.body(15, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                }
                .buttonStyle(PrimaryButton())
            }
        }
    }

    private var focusedSpotting: Spotting? {
        guard let focused else { return nil }
        return spottings.first { $0.id == focused }
    }

    // MARK: Buttons & helpers

    private func roundButton(system: String, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                Circle().fill(Theme.surface.opacity(0.85)).frame(width: size, height: size)
                Circle().strokeBorder(Theme.mist, lineWidth: 1).frame(width: size, height: size)
                Image(systemName: system)
                    .font(.system(size: size * 0.4, weight: .medium))
                    .foregroundStyle(Theme.parchment)
            }
        }
    }

    private func permissionPrompt(icon: String, title: String, body: String) -> some View {
        VStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 40))
                .foregroundStyle(Theme.gold)
            Text(title)
                .font(Theme.display(22, weight: .medium))
                .foregroundStyle(Theme.parchment)
                .multilineTextAlignment(.center)
            Text(body)
                .font(Theme.body(15))
                .foregroundStyle(Theme.parchmentDim)
                .multilineTextAlignment(.center)
            Button {
                showPicker = true
            } label: {
                Label("Choisir une photo", systemImage: "photo")
                    .font(Theme.body(15, weight: .semibold))
                    .padding(.horizontal, 22).padding(.vertical, 12)
            }
            .buttonStyle(PrimaryButton())
            .padding(.top, 4)
        }
        .padding(32)
    }

    /// The rect an aspect-fit image actually occupies inside a container — so markers land
    /// on the visible image, not the letterboxed bars.
    private func fittedRect(image: CGSize, in container: CGSize) -> CGRect {
        guard image.width > 0, image.height > 0 else { return CGRect(origin: .zero, size: container) }
        let scale = min(container.width / image.width, container.height / image.height)
        let w = image.width * scale
        let h = image.height * scale
        let x = (container.width - w) / 2
        let y = (container.height - h) / 2
        return CGRect(x: x, y: y, width: w, height: h)
    }

    // MARK: Flow

    private func shoot() async {
        do {
            let image = try await camera.capture()
            camera.stop()
            await examine(image)
        } catch {
            errorText = "La photo n'a pas pu être prise. Réessaie."
        }
    }

    /// Send an upright image to Claude and reveal the result.
    private func examine(_ image: UIImage) async {
        let upright = ImageWork.upright(image)
        captured = upright
        spottings = []
        focused = nil
        saved = []
        withAnimation { phase = .reading }

        let scaled = ImageWork.downscaled(upright)
        guard let jpeg = ImageWork.jpeg(scaled) else {
            errorText = VisionError.badImage.errorDescription
            withAnimation { phase = .revealed }
            return
        }
        do {
            let found = try await vision.spot(jpeg: jpeg, lang: AppLang.current)
            spottings = found
            if found.count == 1 { focused = found.first?.id }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { phase = .revealed }
        } catch {
            errorText = (error as? VisionError)?.errorDescription ?? error.localizedDescription
            withAnimation { phase = .revealed }   // show the (creature-less) image with the error
        }
    }

    private func save(_ s: Spotting) {
        guard let captured else { return }
        guard let cropData = ImageWork.cropJPEG(captured, box: s.box),
              let sceneData = ImageWork.jpeg(ImageWork.downscaled(captured, maxEdge: 1280)) else {
            errorText = "Impossible d'enregistrer cette créature."
            return
        }
        let creature = Creature(
            name: s.name,
            personality: s.personality,
            cropData: cropData,
            sceneData: sceneData,
            box: s.box
        )
        modelContext.insert(creature)
        try? modelContext.save()
        withAnimation { _ = saved.insert(s.id) }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func reset() {
        captured = nil
        spottings = []
        focused = nil
        saved = []
        withAnimation { phase = .live }
        camera.start()
    }
}

// MARK: - Button styles

struct PrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Theme.ink)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.gold)
            )
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

struct SecondaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Theme.parchment)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Theme.mist, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

// MARK: - Shimmer eye (reading indicator)

private struct ShimmerEye: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var on = false
    var body: some View {
        Image(systemName: "eye")
            .font(.system(size: 46, weight: .light))
            .foregroundStyle(Theme.gold)
            .opacity(reduceMotion ? 1 : (on ? 1 : 0.35))
            .shadow(color: Theme.gold.opacity(0.5), radius: 16)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { on = true }
            }
    }
}
