import AVFoundation
import SwiftUI
import UIKit

/// A small AVFoundation camera engine: starts a back-camera session, shows a live preview
/// (via `CameraPreview`), and captures a single still as an upright `UIImage`. Observable so
/// the SwiftUI capture screen can react to authorization + readiness.
@MainActor
@Observable
final class CameraController: NSObject {
    enum Status { case idle, denied, ready, failed }

    private(set) var status: Status = .idle

    // The AVFoundation objects are configured and driven on a private serial queue, never
    // the main actor — so they're `nonisolated`. AVCaptureSession is safe to mutate from a
    // single dedicated queue, which is exactly how we use it. Only `status` (UI state) lives
    // on the main actor, mutated via `setStatus`.
    nonisolated let session = AVCaptureSession()
    nonisolated private let output = AVCapturePhotoOutput()
    nonisolated private let queue = DispatchQueue(label: "app.atelier.pareidolia.camera")

    private var captureContinuation: CheckedContinuation<UIImage, Error>?

    enum CaptureError: Error { case notReady, noImage }

    private nonisolated func setStatus(_ new: Status) {
        Task { @MainActor in self.status = new }
    }

    /// Ask for permission and configure the session if granted.
    func prepare() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configure()
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            if granted { configure() } else { status = .denied }
        default:
            status = .denied
        }
    }

    nonisolated private func configure() {
        queue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            self.session.sessionPreset = .photo

            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                  let input = try? AVCaptureDeviceInput(device: device),
                  self.session.canAddInput(input) else {
                self.session.commitConfiguration()
                self.setStatus(.failed)
                return
            }
            self.session.addInput(input)
            if self.session.canAddOutput(self.output) {
                self.session.addOutput(self.output)
            }
            self.session.commitConfiguration()
            self.session.startRunning()
            self.setStatus(.ready)
        }
    }

    nonisolated func start() {
        queue.async { [weak self] in
            guard let self, !self.session.isRunning else { return }
            self.session.startRunning()
        }
    }

    nonisolated func stop() {
        queue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    /// Capture a single upright still.
    func capture() async throws -> UIImage {
        guard status == .ready else { throw CaptureError.notReady }
        return try await withCheckedThrowingContinuation { continuation in
            self.captureContinuation = continuation
            let settings = AVCapturePhotoSettings()
            self.output.capturePhoto(with: settings, delegate: self)
        }
    }
}

extension CameraController: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput,
                                 didFinishProcessingPhoto photo: AVCapturePhoto,
                                 error: Error?) {
        let result: Result<UIImage, Error>
        if let error {
            result = .failure(error)
        } else if let data = photo.fileDataRepresentation(), let image = UIImage(data: data) {
            result = .success(ImageWork.upright(image))
        } else {
            result = .failure(CaptureError.noImage)
        }
        Task { @MainActor in
            let cont = self.captureContinuation
            self.captureContinuation = nil
            switch result {
            case .success(let image): cont?.resume(returning: image)
            case .failure(let err): cont?.resume(throwing: err)
            }
        }
    }
}

/// A `UIViewRepresentable` live preview layer for the camera session.
struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.videoPreviewLayer.session = session
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.videoPreviewLayer.session = session
    }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var videoPreviewLayer: AVCaptureVideoPreviewLayer {
            layer as! AVCaptureVideoPreviewLayer
        }
    }
}
