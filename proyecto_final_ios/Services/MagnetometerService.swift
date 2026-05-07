import Foundation
import CoreMotion
import Combine

struct MagnetometerReading {
    let timestamp: Date
    let x: Double
    let y: Double
    let z: Double

    var magnitude: Double {
        sqrt((x * x) + (y * y) + (z * z))
    }
}

@MainActor
final class MagnetometerService: ObservableObject {
    @Published var isRunning = false
    @Published var latestReading: MagnetometerReading?
    @Published var errorMessage: String?

    private let motionManager = CMMotionManager()
    private let queue = OperationQueue()

    private(set) var capturedReadings: [MagnetometerReading] = []

    init() {
        queue.name = "MagnetometerQueue"
        queue.qualityOfService = .userInitiated
    }

    var isAvailable: Bool {
        motionManager.isMagnetometerAvailable
    }

    func start(updateInterval: TimeInterval = 0.2) {
        guard isAvailable else {
            errorMessage = "El magnetómetro no está disponible en este dispositivo."
            isRunning = false
            return
        }

        guard !motionManager.isMagnetometerActive else { return }

        capturedReadings.removeAll()
        latestReading = nil
        errorMessage = nil
        isRunning = true
        motionManager.magnetometerUpdateInterval = updateInterval

        motionManager.startMagnetometerUpdates(to: queue) { [weak self] data, error in
            guard let self else { return }

            if let error {
                Task { @MainActor in
                    self.errorMessage = error.localizedDescription
                    self.isRunning = false
                    self.motionManager.stopMagnetometerUpdates()
                }
                return
            }

            guard let data else { return }

            let reading = MagnetometerReading(
                timestamp: Date(),
                x: data.magneticField.x,
                y: data.magneticField.y,
                z: data.magneticField.z
            )

            Task { @MainActor in
                self.latestReading = reading
                self.capturedReadings.append(reading)
            }
        }
    }

    func stop() {
        motionManager.stopMagnetometerUpdates()
        isRunning = false
    }

    func reset() {
        stop()
        latestReading = nil
        capturedReadings.removeAll()
        errorMessage = nil
    }
}
