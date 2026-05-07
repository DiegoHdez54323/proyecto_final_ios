import Foundation
import CoreMotion
import Combine

struct GyroscopeReading {
    let timestamp: Date
    let x: Double
    let y: Double
    let z: Double

    var magnitude: Double {
        sqrt((x * x) + (y * y) + (z * z))
    }
}

@MainActor
final class GyroscopeService: ObservableObject {
    @Published var isRunning = false
    @Published var latestReading: GyroscopeReading?
    @Published var errorMessage: String?

    private let motionManager = CMMotionManager()
    private let queue = OperationQueue()

    private(set) var capturedReadings: [GyroscopeReading] = []

    init() {
        queue.name = "GyroscopeQueue"
        queue.qualityOfService = .userInitiated
    }

    var isAvailable: Bool {
        motionManager.isGyroAvailable
    }

    func start(updateInterval: TimeInterval = 0.2) {
        guard isAvailable else {
            errorMessage = "El giroscopio no está disponible en este dispositivo."
            isRunning = false
            return
        }

        guard !motionManager.isGyroActive else { return }

        capturedReadings.removeAll()
        latestReading = nil
        errorMessage = nil
        isRunning = true

        motionManager.gyroUpdateInterval = updateInterval

        motionManager.startGyroUpdates(to: queue) { [weak self] data, error in
            guard let self else { return }

            if let error {
                Task { @MainActor in
                    self.errorMessage = error.localizedDescription
                    self.isRunning = false
                    self.motionManager.stopGyroUpdates()
                }
                return
            }

            guard let data else { return }

            let reading = GyroscopeReading(
                timestamp: Date(),
                x: data.rotationRate.x,
                y: data.rotationRate.y,
                z: data.rotationRate.z
            )

            Task { @MainActor in
                self.latestReading = reading
                self.capturedReadings.append(reading)
            }
        }
    }

    func stop() {
        motionManager.stopGyroUpdates()
        isRunning = false
    }

    func reset() {
        stop()
        latestReading = nil
        capturedReadings.removeAll()
        errorMessage = nil
    }
}
