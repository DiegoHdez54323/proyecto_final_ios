import Foundation
import CoreMotion
import Combine

struct AccelerometerReading {
    let timestamp: Date
    let x: Double
    let y: Double
    let z: Double

    var magnitude: Double {
        sqrt((x * x) + (y * y) + (z * z))
    }
}

@MainActor
final class AccelerometerService: ObservableObject {
    @Published var isRunning = false
    @Published var latestReading: AccelerometerReading?
    @Published var errorMessage: String?

    private let motionManager = CMMotionManager()
    private let queue = OperationQueue()

    private(set) var capturedReadings: [AccelerometerReading] = []

    init() {
        queue.name = "AccelerometerQueue"
        queue.qualityOfService = .userInitiated
    }

    var isAvailable: Bool {
        motionManager.isAccelerometerAvailable
    }

    func start(updateInterval: TimeInterval = 0.2) {
        guard isAvailable else {
            errorMessage = "El acelerómetro no está disponible en este dispositivo."
            isRunning = false
            return
        }

        guard !motionManager.isAccelerometerActive else { return }

        capturedReadings.removeAll()
        latestReading = nil
        errorMessage = nil
        isRunning = true

        motionManager.accelerometerUpdateInterval = updateInterval

        motionManager.startAccelerometerUpdates(to: queue) { [weak self] data, error in
            guard let self else { return }

            if let error {
                Task { @MainActor in
                    self.errorMessage = error.localizedDescription
                    self.isRunning = false
                    self.motionManager.stopAccelerometerUpdates()
                }
                return
            }

            guard let data else { return }

            let reading = AccelerometerReading(
                timestamp: Date(),
                x: data.acceleration.x,
                y: data.acceleration.y,
                z: data.acceleration.z
            )

            Task { @MainActor in
                self.latestReading = reading
                self.capturedReadings.append(reading)
            }
        }
    }

    func stop() {
        motionManager.stopAccelerometerUpdates()
        isRunning = false
    }

    func reset() {
        stop()
        latestReading = nil
        capturedReadings.removeAll()
        errorMessage = nil
    }
}
