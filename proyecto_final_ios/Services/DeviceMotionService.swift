import Foundation
import CoreMotion
import Combine

struct DeviceMotionReading {
    let timestamp: Date

    // Attitude
    let pitch: Double
    let roll: Double
    let yaw: Double

    // Gravity
    let gravityX: Double
    let gravityY: Double
    let gravityZ: Double

    // User acceleration
    let userAccX: Double
    let userAccY: Double
    let userAccZ: Double

    // Rotation rate
    let rotationX: Double
    let rotationY: Double
    let rotationZ: Double
}

@MainActor
final class DeviceMotionService: ObservableObject {
    @Published var isRunning = false
    @Published var latestReading: DeviceMotionReading?
    @Published var errorMessage: String?

    private let motionManager = CMMotionManager()
    private let queue = OperationQueue()

    private(set) var capturedReadings: [DeviceMotionReading] = []

    init() {
        queue.name = "DeviceMotionQueue"
        queue.qualityOfService = .userInitiated
    }

    var isAvailable: Bool {
        motionManager.isDeviceMotionAvailable
    }

    func start(updateInterval: TimeInterval = 0.2) {
        guard isAvailable else {
            errorMessage = "Device Motion no está disponible en este dispositivo."
            isRunning = false
            return
        }

        guard !motionManager.isDeviceMotionActive else { return }

        capturedReadings.removeAll()
        latestReading = nil
        errorMessage = nil
        isRunning = true

        motionManager.deviceMotionUpdateInterval = updateInterval

        motionManager.startDeviceMotionUpdates(to: queue) { [weak self] data, error in
            guard let self else { return }

            if let error {
                Task { @MainActor in
                    self.errorMessage = error.localizedDescription
                    self.isRunning = false
                    self.motionManager.stopDeviceMotionUpdates()
                }
                return
            }

            guard let data else { return }

            let reading = DeviceMotionReading(
                timestamp: Date(),
                pitch: data.attitude.pitch,
                roll: data.attitude.roll,
                yaw: data.attitude.yaw,
                gravityX: data.gravity.x,
                gravityY: data.gravity.y,
                gravityZ: data.gravity.z,
                userAccX: data.userAcceleration.x,
                userAccY: data.userAcceleration.y,
                userAccZ: data.userAcceleration.z,
                rotationX: data.rotationRate.x,
                rotationY: data.rotationRate.y,
                rotationZ: data.rotationRate.z
            )

            Task { @MainActor in
                self.latestReading = reading
                self.capturedReadings.append(reading)
            }
        }
    }

    func stop() {
        motionManager.stopDeviceMotionUpdates()
        isRunning = false
    }

    func reset() {
        stop()
        latestReading = nil
        capturedReadings.removeAll()
        errorMessage = nil
    }
}
