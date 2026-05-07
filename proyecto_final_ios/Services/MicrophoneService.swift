import Foundation
import AVFoundation
import Combine

struct MicrophoneLevelReading {
    let timestamp: Date
    let averagePower: Double
    let peakPower: Double
}

@MainActor
final class MicrophoneService: NSObject, ObservableObject, AVAudioRecorderDelegate {
    @Published var isRunning = false
    @Published var latestReading: MicrophoneLevelReading?
    @Published var errorMessage: String?
    @Published var permissionGranted = false

    private var recorder: AVAudioRecorder?
    private var timer: Timer?
    private(set) var capturedReadings: [MicrophoneLevelReading] = []
    private(set) var recordingURL: URL?
    @Published private(set) var savedRecordingURL: URL?

    override init() {
        super.init()
    }

    func requestPermission() async {
        let granted = await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { allowed in
                continuation.resume(returning: allowed)
            }
        }
        permissionGranted = granted
        if !granted {
            errorMessage = "El permiso de micrófono fue denegado."
        }
    }

    func start() {
        guard !isRunning else { return }
        guard permissionGranted else {
            errorMessage = "El permiso de micrófono no está concedido."
            return
        }

        errorMessage = nil
        capturedReadings.removeAll()
        latestReading = nil

        let session = AVAudioSession.sharedInstance()
        do {
            timer?.invalidate()
            timer = nil

            try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker])
            try session.setActive(true)

            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("mic-\(UUID().uuidString).m4a")
            recordingURL = url

            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44_100,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]

            let recorder = try AVAudioRecorder(url: url, settings: settings)
            recorder.delegate = self
            recorder.isMeteringEnabled = true
            recorder.prepareToRecord()
            recorder.record()

            self.recorder = recorder
            self.isRunning = true

            timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
                guard let self, let recorder = self.recorder else { return }
                recorder.updateMeters()
                let reading = MicrophoneLevelReading(
                    timestamp: Date(),
                    averagePower: Double(recorder.averagePower(forChannel: 0)),
                    peakPower: Double(recorder.peakPower(forChannel: 0))
                )
                self.latestReading = reading
                self.capturedReadings.append(reading)
            }
        } catch {
            errorMessage = error.localizedDescription
            isRunning = false
        }
    }

    func stop() {
        stop(saveToDocuments: true)
    }

    func stop(saveToDocuments: Bool) {
        timer?.invalidate()
        timer = nil
        recorder?.stop()
        recorder = nil
        isRunning = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)

        if saveToDocuments, let recordingURL {
            let fileName = "grabacion_\(Int(Date().timeIntervalSince1970)).m4a"
            savedRecordingURL = try? MediaFileManager.saveToDocuments(from: recordingURL, suggestedFileName: fileName)
        }
    }

    func reset() {
        stop(saveToDocuments: false)
        latestReading = nil
        capturedReadings.removeAll()
        errorMessage = nil
        recordingURL = nil
        savedRecordingURL = nil
    }
}
