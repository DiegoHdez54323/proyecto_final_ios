import Foundation
import SwiftData

@Model
final class SensorSample {
    @Attribute(.unique) var id: UUID

    // Momento exacto de la lectura/evento
    var timestamp: Date

    // Ej. "reading", "event", "locationPoint", "audioLevel"
    var kind: String

    // Datos flexibles en JSON string
    var payloadJSON: String

    // Relación inversa
    var run: SensorRun?

    init(
        id: UUID = UUID(),
        timestamp: Date = .now,
        kind: String,
        payloadJSON: String,
        run: SensorRun? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.kind = kind
        self.payloadJSON = payloadJSON
        self.run = run
    }
}
