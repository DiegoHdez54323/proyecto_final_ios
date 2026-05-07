import Foundation
import UIKit
import Combine

struct ProximityReading {
    let timestamp: Date
    let isNear: Bool
}

@MainActor
final class ProximityService: ObservableObject {
    @Published var isRunning = false
    @Published var isAvailable = true
    @Published var latestReading: ProximityReading?
    @Published var errorMessage: String?

    private(set) var capturedReadings: [ProximityReading] = []

    func start() {
        guard !isRunning else { return }
        errorMessage = nil
        capturedReadings.removeAll()
        latestReading = nil

        UIDevice.current.isProximityMonitoringEnabled = true
        isAvailable = UIDevice.current.isProximityMonitoringEnabled

        guard isAvailable else {
            errorMessage = "El sensor de proximidad no está disponible en este dispositivo."
            UIDevice.current.isProximityMonitoringEnabled = false
            return
        }

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleProximityChange),
            name: UIDevice.proximityStateDidChangeNotification,
            object: nil
        )

        let initial = ProximityReading(timestamp: Date(), isNear: UIDevice.current.proximityState)
        latestReading = initial
        capturedReadings.append(initial)
        isRunning = true
    }

    func stop() {
        NotificationCenter.default.removeObserver(self, name: UIDevice.proximityStateDidChangeNotification, object: nil)
        UIDevice.current.isProximityMonitoringEnabled = false
        isRunning = false
    }

    func reset() {
        stop()
        latestReading = nil
        capturedReadings.removeAll()
        errorMessage = nil
    }

    @objc private func handleProximityChange() {
        let reading = ProximityReading(timestamp: Date(), isNear: UIDevice.current.proximityState)
        latestReading = reading
        capturedReadings.append(reading)
    }
}
