import Foundation

enum SensorType: String, Codable, CaseIterable, Identifiable {
    case accelerometer
    case gyroscope
    case magnetometer
    case deviceMotion
    case location
    case heading
    case barometer
    case proximity
    case microphone
    case camera

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .accelerometer: return "Acelerómetro"
        case .gyroscope: return "Giroscopio"
        case .magnetometer: return "Magnetómetro"
        case .deviceMotion: return "Device Motion"
        case .location: return "Ubicación"
        case .heading: return "Brújula / Heading"
        case .barometer: return "Barómetro / Altitud"
        case .proximity: return "Proximidad"
        case .microphone: return "Micrófono"
        case .camera: return "Cámara"
        }
    }

    var shortDescription: String {
        switch self {
        case .accelerometer:
            return "Mide aceleración en ejes X, Y y Z."
        case .gyroscope:
            return "Mide velocidad angular."
        case .magnetometer:
            return "Mide campo magnético."
        case .deviceMotion:
            return "Entrega orientación y movimiento fusionado."
        case .location:
            return "Registra coordenadas GPS."
        case .heading:
            return "Obtiene el rumbo del dispositivo."
        case .barometer:
            return "Lee presión y altitud relativa."
        case .proximity:
            return "Detecta cercanía al sensor."
        case .microphone:
            return "Captura nivel o audio del micrófono."
        case .camera:
            return "Prueba captura de cámara."
        }
    }
}

enum RunStatus: String, Codable, CaseIterable {
    case pending
    case running
    case completed
    case cancelled
    case failed
    case permissionDenied
    case unavailable
}
