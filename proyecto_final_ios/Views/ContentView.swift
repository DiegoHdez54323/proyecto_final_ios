import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query private var settings: [AppSettings]

    @State private var isUnlocked = false

    private var biometricLockEnabled: Bool {
        settings.first?.biometricLockEnabled ?? true
    }

    var body: some View {
        Group {
            if biometricLockEnabled && !isUnlocked {
                LockScreenView {
                    isUnlocked = true
                }
            } else {
                HomeView()
            }
        }
        .task {
            ensureSettingsExists()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if biometricLockEnabled && (newPhase == .background || newPhase == .inactive) {
                isUnlocked = false
            }
        }
    }

    private func ensureSettingsExists() {
        guard settings.isEmpty else { return }

        let appSettings = AppSettings(biometricLockEnabled: true)
        modelContext.insert(appSettings)

        do {
            try modelContext.save()
        } catch {
            print("Error creando AppSettings: \(error)")
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [SensorRun.self, SensorSample.self, AppSettings.self], inMemory: true)
}
