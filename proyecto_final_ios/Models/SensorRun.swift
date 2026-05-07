import Foundation
import SwiftData
import UIKit

@Model
final class SensorRun {
    @Attribute(.unique) var id: UUID

    // Qué sensor se probó
    var sensorTypeRaw: String

    // Título amigable para mostrar en UI
    var title: String

    // Estado de la corrida
    var statusRaw: String

    // Tiempos
    var startedAt: Date
    var endedAt: Date?

    // Datos generales
    var notes: String
    var summaryJSON: String
    var sampleCount: Int

    // Metadata del dispositivo
    var deviceModel: String
    var systemName: String
    var systemVersion: String

    // Archivo real generado por ejercicios como cámara o micrófono.
    // Ejemplos:
    // mediaType = "image", mediaFileName = "photo_UUID.jpg"
    // mediaType = "audio", mediaFileName = "recording_UUID.m4a"
    var mediaType: String
    var mediaFileName: String

    // Relación con muestras
    @Relationship(deleteRule: .cascade, inverse: \SensorSample.run)
    var samples: [SensorSample] = []

    init(
        id: UUID = UUID(),
        sensorType: SensorType,
        title: String? = nil,
        status: RunStatus = .pending,
        startedAt: Date = .now,
        endedAt: Date? = nil,
        notes: String = "",
        summaryJSON: String = "{}",
        sampleCount: Int = 0,
        deviceModel: String = UIDevice.current.model,
        systemName: String = UIDevice.current.systemName,
        systemVersion: String = UIDevice.current.systemVersion,
        mediaType: String = "",
        mediaFileName: String = ""
    ) {
        self.id = id
        self.sensorTypeRaw = sensorType.rawValue
        self.title = title ?? sensorType.displayName
        self.statusRaw = status.rawValue
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.notes = notes
        self.summaryJSON = summaryJSON
        self.sampleCount = sampleCount
        self.deviceModel = deviceModel
        self.systemName = systemName
        self.systemVersion = systemVersion
        self.mediaType = mediaType
        self.mediaFileName = mediaFileName
    }
}
