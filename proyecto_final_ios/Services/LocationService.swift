import Foundation
import CoreLocation
import Combine

struct LocationReading {
    let timestamp: Date
    let latitude: Double
    let longitude: Double
    let altitude: Double
    let horizontalAccuracy: Double
    let verticalAccuracy: Double
    let speed: Double
    let course: Double
}

@MainActor
final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var isRunning = false
    @Published var latestReading: LocationReading?
    @Published var errorMessage: String?
    @Published var authorizationStatus: CLAuthorizationStatus

    private let locationManager = CLLocationManager()
    private(set) var capturedReadings: [LocationReading] = []

    override init() {
        self.authorizationStatus = locationManager.authorizationStatus
        super.init()

        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = 5
    }

    var isAuthorized: Bool {
        authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways
    }

    var isDenied: Bool {
        authorizationStatus == .denied || authorizationStatus == .restricted
    }

    func requestPermissionIfNeeded() {
        if authorizationStatus == .notDetermined {
            locationManager.requestWhenInUseAuthorization()
        }
    }

    func start() {
        errorMessage = nil

        guard CLLocationManager.locationServicesEnabled() else {
            errorMessage = "Los servicios de ubicación están desactivados en el dispositivo."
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

        locationManager.startUpdatingLocation()
        isRunning = true
    }

    func stop() {
        locationManager.stopUpdatingLocation()
        isRunning = false
    }

    func reset() {
        stop()
        latestReading = nil
        capturedReadings.removeAll()
        errorMessage = nil
    }

    // MARK: - CLLocationManagerDelegate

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

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard !locations.isEmpty else { return }

        Task { @MainActor in
            for location in locations {
                let reading = LocationReading(
                    timestamp: location.timestamp,
                    latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude,
                    altitude: location.altitude,
                    horizontalAccuracy: location.horizontalAccuracy,
                    verticalAccuracy: location.verticalAccuracy,
                    speed: location.speed,
                    course: location.course
                )

                self.latestReading = reading
                self.capturedReadings.append(reading)
            }
        }
    }
}
