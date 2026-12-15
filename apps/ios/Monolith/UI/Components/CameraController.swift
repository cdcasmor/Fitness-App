import AVFoundation
import UIKit

/// U4: AVFoundation session wrapper for the full-screen live camera.
/// All session work runs on a private serial queue; results come back on the main actor.
final class CameraController: NSObject, AVCapturePhotoCaptureDelegate, @unchecked Sendable {
    let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "monolith.camera")
    private let output = AVCapturePhotoOutput()
    private var input: AVCaptureDeviceInput?
    private var onPhoto: (@MainActor (Data?) -> Void)?
    private(set) var position: AVCaptureDevice.Position = .back

    static func authorize() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: true
        case .notDetermined: await AVCaptureDevice.requestAccess(for: .video)
        default: false
        }
    }

    func start(position: AVCaptureDevice.Position) {
        self.position = position
        queue.async { [self] in
            session.beginConfiguration()
            session.sessionPreset = .photo
            if let input { session.removeInput(input) }
            if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
               let newInput = try? AVCaptureDeviceInput(device: device), session.canAddInput(newInput) {
                session.addInput(newInput)
                input = newInput
            }
            if !session.outputs.contains(output), session.canAddOutput(output) { session.addOutput(output) }
            session.commitConfiguration()
            if !session.isRunning { session.startRunning() }
        }
    }

    func stop() { queue.async { [self] in if session.isRunning { session.stopRunning() } } }

    func capture(flash: Bool, completion: @escaping @MainActor (Data?) -> Void) {
        onPhoto = completion
        queue.async { [self] in
            let settings = AVCapturePhotoSettings()
            if flash, output.supportedFlashModes.contains(.on) { settings.flashMode = .on }
            output.capturePhoto(with: settings, delegate: self)
        }
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let data = photo.fileDataRepresentation().flatMap { UIImage(data: $0)?.jpegData(compressionQuality: 0.8) }
        let callback = onPhoto
        Task { @MainActor in callback?(data) }
    }
}
