import Foundation
import AVFoundation
import UIKit
import Combine
import Photos

@MainActor
final class CameraService: NSObject, ObservableObject {
    @Published var isConfigured = false
    @Published var isRunning = false
    @Published var permissionGranted = false
    @Published var errorMessage: String?
    @Published var capturedImage: UIImage?
    @Published var capturedImageURL: URL?
    @Published var capturedImageData: Data?
    @Published var isRecordingVideo = false
    @Published var recordedVideoURL: URL?

    let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let movieOutput = AVCaptureMovieFileOutput()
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
                  self.session.canAddOutput(self.photoOutput),
                  self.session.canAddOutput(self.movieOutput)
            else {
                Task { @MainActor in
                    self.errorMessage = "No se pudo configurar la cámara."
                }
                self.session.commitConfiguration()
                return
            }

            self.session.addInput(input)
            self.session.addOutput(self.photoOutput)
            self.session.addOutput(self.movieOutput)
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
                        self?.savePhotoToLibrary(image: image)
                    }
                    self?.completion = nil
                    continuation.resume()
                }
            }
            self.photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }

    func startVideoRecording() {
        guard isConfigured, isRunning else {
            errorMessage = "La sesión de cámara no está lista para grabar video."
            return
        }
        guard !isRecordingVideo else { return }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("video-\(UUID().uuidString).mov")
        if FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.removeItem(at: url)
        }
        movieOutput.startRecording(to: url, recordingDelegate: self)
        isRecordingVideo = true
        errorMessage = nil
    }

    func stopVideoRecording() {
        guard isRecordingVideo else { return }
        movieOutput.stopRecording()
    }

    func resetCapture() {
        capturedImage = nil
        capturedImageURL = nil
        capturedImageData = nil
        recordedVideoURL = nil
        isRecordingVideo = false
        errorMessage = nil
    }

    private func savePhotoToLibrary(image: UIImage) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else { return }
            UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
        }
    }

    private func saveVideoToLibrary(url: URL) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else { return }
            UISaveVideoAtPathToSavedPhotosAlbum(url.path, nil, nil, nil)
        }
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

extension CameraService: AVCaptureFileOutputRecordingDelegate {
    nonisolated func fileOutput(_ output: AVCaptureFileOutput,
                                didFinishRecordingTo outputFileURL: URL,
                                from connections: [AVCaptureConnection],
                                error: Error?) {
        Task { @MainActor in
            self.isRecordingVideo = false
            if let error {
                self.errorMessage = error.localizedDescription
                return
            }
            self.recordedVideoURL = outputFileURL
            self.saveVideoToLibrary(url: outputFileURL)
        }
    }
}
