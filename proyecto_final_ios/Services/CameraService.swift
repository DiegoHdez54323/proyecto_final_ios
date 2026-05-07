import Foundation
import AVFoundation
import UIKit
import Combine

@MainActor
final class CameraService: NSObject, ObservableObject {
    @Published var isConfigured = false
    @Published var isRunning = false
    @Published var permissionGranted = false
    @Published var errorMessage: String?
    @Published var capturedImage: UIImage?
    @Published var capturedImageURL: URL?
    @Published var capturedImageData: Data?

    let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let sessionQueue = DispatchQueue(label: "CameraSessionQueue")
    private var completion: ((Data?) -> Void)?

    func requestPermission() async {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            permissionGranted = true
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            permissionGranted = granted
            if !granted { errorMessage = "El permiso de cámara fue denegado." }
        default:
            permissionGranted = false
            errorMessage = "El permiso de cámara fue denegado o restringido."
        }
    }

    func configureSession() {
        guard permissionGranted else { return }
        guard !isConfigured else { return }

        sessionQueue.async {
            self.session.beginConfiguration()
            self.session.sessionPreset = .photo

            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                  let input = try? AVCaptureDeviceInput(device: device),
                  self.session.canAddInput(input),
                  self.session.canAddOutput(self.photoOutput)
            else {
                Task { @MainActor in
                    self.errorMessage = "No se pudo configurar la cámara."
                }
                self.session.commitConfiguration()
                return
            }

            self.session.addInput(input)
            self.session.addOutput(self.photoOutput)
            self.session.commitConfiguration()

            Task { @MainActor in
                self.isConfigured = true
            }
        }
    }

    func startSession() {
        guard isConfigured else { return }
        sessionQueue.async {
            guard !self.session.isRunning else { return }
            self.session.startRunning()
            Task { @MainActor in self.isRunning = true }
        }
    }

    func stopSession() {
        sessionQueue.async {
            guard self.session.isRunning else { return }
            self.session.stopRunning()
            Task { @MainActor in self.isRunning = false }
        }
    }

    func capturePhoto() async {
        guard isConfigured else {
            errorMessage = "La cámara no está configurada."
            return
        }
        guard isRunning else {
            errorMessage = "La sesión de cámara no está activa."
            return
        }
        let settings = AVCapturePhotoSettings()
        await withCheckedContinuation { continuation in
            self.completion = { [weak self] data in
                Task { @MainActor in
                    if let data,
                       let image = UIImage(data: data) {
                        self?.capturedImage = image
                        self?.capturedImageData = data

                        // Mantener también una copia temporal solo para depuración/compatibilidad.
                        let url = FileManager.default.temporaryDirectory
                            .appendingPathComponent("photo-\(UUID().uuidString).jpg")
                        try? data.write(to: url)
                        self?.capturedImageURL = url
                    }
                    self?.completion = nil
                    continuation.resume()
                }
            }
            self.photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }

    func resetCapture() {
        capturedImage = nil
        capturedImageURL = nil
        capturedImageData = nil
        errorMessage = nil
    }
}

extension CameraService: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if let error {
            Task { @MainActor in
                self.errorMessage = error.localizedDescription
                self.completion?(nil)
            }
            return
        }
        let data = photo.fileDataRepresentation()
        Task { @MainActor in
            self.completion?(data)
            self.completion = nil
        }
    }
}
