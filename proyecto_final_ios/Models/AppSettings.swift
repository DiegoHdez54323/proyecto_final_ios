import Foundation
import SwiftData

@Model
final class AppSettings {
    @Attribute(.unique) var id: UUID

    // Bloqueo local de la app. No representa usuarios ni datos biométricos crudos.
    var biometricLockEnabled: Bool

    // Metadata de la última autenticación local.
    var lastUnlockedAt: Date?
    var lastBiometryType: String
    var lastUnlockResult: String

    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        biometricLockEnabled: Bool = true,
        lastUnlockedAt: Date? = nil,
        lastBiometryType: String = "",
        lastUnlockResult: String = "",
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.biometricLockEnabled = biometricLockEnabled
        self.lastUnlockedAt = lastUnlockedAt
        self.lastBiometryType = lastBiometryType
        self.lastUnlockResult = lastUnlockResult
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
