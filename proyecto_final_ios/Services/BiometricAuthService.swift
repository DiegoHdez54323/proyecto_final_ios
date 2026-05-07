import Foundation
import LocalAuthentication
import Combine

@MainActor
final class BiometricAuthService: ObservableObject {
    @Published var canUseBiometrics = false
    @Published var biometryTypeDisplayName = "No disponible"
    @Published var errorMessage: String?
    @Published var isAuthenticating = false

    func refreshBiometryInfo() {
        let context = LAContext()
        var error: NSError?

        canUseBiometrics = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        biometryTypeDisplayName = displayName(for: context.biometryType)

        if !canUseBiometrics {
            errorMessage = readableMessage(from: error) ?? "La biometría no está disponible o no está configurada."
        } else {
            errorMessage = nil
        }
    }

    func authenticate() async -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Cancelar"
        context.localizedFallbackTitle = ""

        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            canUseBiometrics = false
            biometryTypeDisplayName = displayName(for: context.biometryType)
            errorMessage = readableMessage(from: error) ?? "No se puede usar Face ID o Touch ID en este momento."
            return false
        }

        canUseBiometrics = true
        biometryTypeDisplayName = displayName(for: context.biometryType)
        errorMessage = nil
        isAuthenticating = true

        let reason = "Desbloquea Sensor Lab para acceder a tus corridas de sensores."

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: reason
            )
            isAuthenticating = false
            return success
        } catch {
            isAuthenticating = false
            errorMessage = readableMessage(from: error as NSError) ?? error.localizedDescription
            return false
        }
    }

    private func displayName(for type: LABiometryType) -> String {
        switch type {
        case .none:
            return "No disponible"
        case .touchID:
            return "Touch ID"
        case .faceID:
            return "Face ID"
        case .opticID:
            return "Optic ID"
        @unknown default:
            return "Biometría desconocida"
        }
    }

    private func readableMessage(from error: NSError?) -> String? {
        guard let error else { return nil }

        guard let laError = LAError.Code(rawValue: error.code) else {
            return error.localizedDescription
        }

        switch laError {
        case .biometryNotAvailable:
            return "Face ID o Touch ID no está disponible en este dispositivo."
        case .biometryNotEnrolled:
            return "No hay Face ID o Touch ID configurado en este dispositivo."
        case .biometryLockout:
            return "La biometría está bloqueada temporalmente. Desbloquea el dispositivo con tu código e intenta de nuevo."
        case .userCancel:
            return "Autenticación cancelada por el usuario."
        case .userFallback:
            return "El usuario eligió otro método de autenticación."
        case .systemCancel:
            return "El sistema canceló la autenticación."
        case .appCancel:
            return "La app canceló la autenticación."
        case .invalidContext:
            return "El contexto de autenticación ya no es válido."
        case .passcodeNotSet:
            return "El dispositivo no tiene código de desbloqueo configurado."
        case .notInteractive:
            return "La autenticación no se puede mostrar en este momento."
        @unknown default:
            return error.localizedDescription
        }
    }
}
