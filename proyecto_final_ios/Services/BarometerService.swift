import Foundation
import CoreMotion
import Combine

struct BarometerReading {
    let timestamp: Date
    let pressureKPA: Double
    let relativeAltitudeMeters: Double
}

@MainActor
final class BarometerService: ObservableObject {
    @Published var isRunning = false
    @Published var latestReading: BarometerReading?
    @Published var errorMessage: String?

    private let altimeter = CMAltimeter()
    private let queue = OperationQueue()
    private(set) var capturedReadings: [BarometerReading] = []

    init() {
        queue.name = "BarometerQueue"
        queue.qualityOfService = .userInitiated
    }

    var isAvailable: Bool { CMAltimeter.isRelativeAltitudeAvailable() }

    func start() {
        guard !isRunning else { return }
        guard isAvailable else {
            errorMessage = "El barómetro/altímetro no está disponible en este dispositivo."
            isRunning = false
            return
        }
        capturedReadings.removeAll()
        latestReading = nil
        errorMessage = nil
        isRunning = true

        altimeter.startRelativeAltitudeUpdates(to: queue) { [weak self] data, error in
            guard let self else { return }
            if let error {
                Task { @MainActor in
                    self.errorMessage = error.localizedDescription
                    self.isRunning = false
                    self.altimeter.stopRelativeAltitudeUpdates()
                }
                return
            }
            guard let data else { return }
            let reading = BarometerReading(
                timestamp: Date(),
                pressureKPA: data.pressure.doubleValue * 10,
                relativeAltitudeMeters: data.relativeAltitude.doubleValue
            )
            Task { @MainActor in
                self.latestReading = reading
                self.capturedReadings.append(reading)
            }
        }
    }

    func stop() {
        altimeter.stopRelativeAltitudeUpdates()
        isRunning = false
    }

    func reset() {
        stop()
        latestReading = nil
        capturedReadings.removeAll()
        errorMessage = nil
    }
}
