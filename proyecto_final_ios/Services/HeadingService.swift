import Foundation
import CoreLocation
import Combine

struct HeadingReading {
    let timestamp: Date
    let magneticHeading: Double
    let trueHeading: Double
    let accuracy: Double
    let x: Double
    let y: Double
    let z: Double
}

@MainActor
final class HeadingService: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var isRunning = false
    @Published var latestReading: HeadingReading?
    @Published var errorMessage: String?
    @Published var authorizationStatus: CLAuthorizationStatus

    private let locationManager = CLLocationManager()
    private(set) var capturedReadings: [HeadingReading] = []

    override init() {
        self.authorizationStatus = locationManager.authorizationStatus
        super.init()
        locationManager.delegate = self
        locationManager.headingFilter = 1
    }

    var isAvailable: Bool { CLLocationManager.headingAvailable() }
    var isAuthorized: Bool { authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways }
    var isDenied: Bool { authorizationStatus == .denied || authorizationStatus == .restricted }

    func requestPermissionIfNeeded() {
        if authorizationStatus == .notDetermined {
            locationManager.requestWhenInUseAuthorization()
        }
    }

    func start() {
        errorMessage = nil
        guard isAvailable else {
            errorMessage = "La brújula no está disponible en este dispositivo."
            return
        }
        guard isAuthorized else {
            if isDenied {
                errorMessage = "El permiso de ubicación está denegado o restringido. Habilítalo en Configuración."
            }
            requestPermissionIfNeeded()
            return
        }
        capturedReadings.removeAll()
        latestReading = nil
        locationManager.startUpdatingHeading()
        isRunning = true
    }

    func stop() {
        locationManager.stopUpdatingHeading()
        isRunning = false
    }

    func reset() {
        stop()
        latestReading = nil
        capturedReadings.removeAll()
        errorMessage = nil
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            self.authorizationStatus = manager.authorizationStatus
            if self.isRunning { return }
            if self.isAuthorized {
                self.start()
            } else if self.isDenied {
                self.errorMessage = "El permiso de ubicación está denegado o restringido. Habilítalo en Configuración."
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.errorMessage = error.localizedDescription
            self.isRunning = false
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        Task { @MainActor in
            let reading = HeadingReading(
                timestamp: Date(),
                magneticHeading: newHeading.magneticHeading,
                trueHeading: newHeading.trueHeading,
                accuracy: newHeading.headingAccuracy,
                x: newHeading.x,
                y: newHeading.y,
                z: newHeading.z
            )
            self.latestReading = reading
            self.capturedReadings.append(reading)
        }
    }
}
