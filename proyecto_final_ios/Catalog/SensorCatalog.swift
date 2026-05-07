import Foundation

struct SensorCatalogItem: Identifiable, Hashable {
    let id: String
    let sensorType: SensorType
    let icon: String
    let title: String
    let subtitle: String
    let category: String
    let requiresPermission: Bool

    init(
        sensorType: SensorType,
        icon: String,
        title: String,
        subtitle: String,
        category: String,
        requiresPermission: Bool
    ) {
        self.id = sensorType.rawValue
        self.sensorType = sensorType
        self.icon = icon
        self.title = title
        self.subtitle = subtitle
        self.category = category
        self.requiresPermission = requiresPermission
    }
}

enum SensorCatalog {
    static let all: [SensorCatalogItem] = [
        .init(
            sensorType: .accelerometer,
            icon: "move.3d",
            title: "Acelerómetro",
            subtitle: "Mide aceleración en X, Y y Z.",
            category: "Movimiento",
            requiresPermission: false
        ),
        .init(
            sensorType: .gyroscope,
            icon: "gyroscope",
            title: "Giroscopio",
            subtitle: "Mide velocidad angular.",
            category: "Movimiento",
            requiresPermission: false
        ),
        .init(
            sensorType: .magnetometer,
            icon: "location.north.line",
            title: "Magnetómetro",
            subtitle: "Lee campo magnético.",
            category: "Movimiento",
            requiresPermission: false
        ),
        .init(
            sensorType: .deviceMotion,
            icon: "iphone.gen3.radiowaves.left.and.right",
            title: "Device Motion",
            subtitle: "Movimiento fusionado del dispositivo.",
            category: "Movimiento",
            requiresPermission: false
        ),
        .init(
            sensorType: .location,
            icon: "location",
            title: "Ubicación",
            subtitle: "Registra coordenadas GPS.",
            category: "Entorno y posición",
            requiresPermission: true
        ),
        .init(
            sensorType: .heading,
            icon: "safari",
            title: "Brújula / Heading",
            subtitle: "Obtiene el rumbo del dispositivo.",
            category: "Entorno y posición",
            requiresPermission: true
        ),
        .init(
            sensorType: .barometer,
            icon: "gauge.medium",
            title: "Barómetro / Altitud",
            subtitle: "Lee presión y altitud relativa.",
            category: "Entorno y posición",
            requiresPermission: false
        ),
        .init(
            sensorType: .proximity,
            icon: "dot.radiowaves.left.and.right",
            title: "Proximidad",
            subtitle: "Detecta cercanía al sensor.",
            category: "Entorno y posición",
            requiresPermission: false
        ),
        .init(
            sensorType: .microphone,
            icon: "mic",
            title: "Micrófono",
            subtitle: "Mide niveles o captura audio.",
            category: "Media",
            requiresPermission: true
        ),
        .init(
            sensorType: .camera,
            icon: "camera",
            title: "Cámara",
            subtitle: "Prueba captura de imagen.",
            category: "Media",
            requiresPermission: true
        )
    ]

    static var grouped: [(category: String, items: [SensorCatalogItem])] {
        let categories = Dictionary(grouping: all, by: \.category)
        return categories
            .map { (category: $0.key, items: $0.value.sorted { $0.title < $1.title }) }
            .sorted { $0.category < $1.category }
    }

    static func item(for sensorType: SensorType) -> SensorCatalogItem? {
        all.first(where: { $0.sensorType == sensorType })
    }
}
