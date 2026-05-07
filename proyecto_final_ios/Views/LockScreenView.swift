import SwiftUI
import SwiftData

struct LockScreenView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var settings: [AppSettings]
    @StateObject private var authService = BiometricAuthService()

    @State private var didAttemptAutomaticUnlock = false

    let onUnlocked: () -> Void

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            VStack(spacing: 14) {
                Image(systemName: iconName)
                    .font(.system(size: 64))
                    .symbolRenderingMode(.hierarchical)

                Text("Sensor Lab bloqueado")
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)

                Text("Usa \(authService.biometryTypeDisplayName) para desbloquear el acceso local a tus corridas de sensores.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            VStack(spacing: 12) {
                Button {
                    Task { await unlockWithBiometrics() }
                } label: {
                    Label(buttonTitle, systemImage: iconName)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(authService.isAuthenticating || !authService.canUseBiometrics)

                if !authService.canUseBiometrics {
                    Button {
                        saveUnlockMetadata(result: "bypass_unavailable")
                        onUnlocked()
                    } label: {
                        Label("Continuar sin biometría", systemImage: "lock.open")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Text("Este botón aparece porque Face ID/Touch ID no está disponible o no está configurado en este dispositivo. En un iPhone real con Face ID configurado, usa el botón principal.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal)

            if let errorMessage = authService.errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            Spacer()

            Text("La app no guarda tu rostro ni datos biométricos. iOS solo informa si la autenticación fue exitosa.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
                .padding(.bottom)
        }
        .padding()
        .task {
            authService.refreshBiometryInfo()

            guard !didAttemptAutomaticUnlock else { return }
            didAttemptAutomaticUnlock = true

            if authService.canUseBiometrics {
                await unlockWithBiometrics()
            }
        }
    }

    private var iconName: String {
        switch authService.biometryTypeDisplayName {
        case "Face ID": return "faceid"
        case "Touch ID": return "touchid"
        default: return "lock.shield"
        }
    }

    private var buttonTitle: String {
        switch authService.biometryTypeDisplayName {
        case "Face ID": return "Desbloquear con Face ID"
        case "Touch ID": return "Desbloquear con Touch ID"
        case "Optic ID": return "Desbloquear con Optic ID"
        default: return "Desbloquear con biometría"
        }
    }

    private func unlockWithBiometrics() async {
        let success = await authService.authenticate()

        if success {
            saveUnlockMetadata(result: "success")
            onUnlocked()
        } else {
            saveUnlockMetadata(result: "failed")
        }
    }

    private func saveUnlockMetadata(result: String) {
        let appSettings = ensureSettings()
        appSettings.lastUnlockedAt = result == "success" || result == "bypass_unavailable" ? .now : appSettings.lastUnlockedAt
        appSettings.lastBiometryType = authService.biometryTypeDisplayName
        appSettings.lastUnlockResult = result
        appSettings.updatedAt = .now

        do {
            try modelContext.save()
        } catch {
            print("Error guardando metadata de autenticación: \(error)")
        }
    }

    private func ensureSettings() -> AppSettings {
        if let existing = settings.first {
            return existing
        }

        let created = AppSettings(biometricLockEnabled: true)
        modelContext.insert(created)
        return created
    }
}
