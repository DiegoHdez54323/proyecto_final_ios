import SwiftUI
import SwiftData

struct ProximityExerciseView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var service = ProximityService()
    @State private var currentRun: SensorRun?
    @State private var didSave = false
    @State private var saveErrorMessage: String?
    @State private var showInfo = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                CardSection("Estado") {
                    infoRow("Disponible", service.isAvailable ? "Sí" : "No")
                    infoRow("Corriendo", service.isRunning ? "Sí" : "No")
                    infoRow("Eventos", "\(service.capturedReadings.count)")
                    if let error = service.errorMessage { Text(error).foregroundStyle(.red) }
                    if let saveErrorMessage { Text(saveErrorMessage).foregroundStyle(.red) }
                    if didSave { Text("Corrida guardada correctamente.").foregroundStyle(.green) }
                }

                CardSection("Estado actual") {
                    if let reading = service.latestReading {
                        infoRow("Cercanía", reading.isNear ? "Objeto cercano" : "Sin objeto cercano")
                    } else {
                        Text("Inicia la corrida para escuchar cambios del sensor.").foregroundStyle(.secondary)
                    }
                }

                CardSection("Controles") {
                    Button {
                        startRun()
                    } label: {
                        Label("Iniciar corrida", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(service.isRunning)

                    Button {
                        finishAndSaveRun(status: .completed, notes: "Corrida finalizada manualmente.")
                    } label: {
                        Label("Detener y guardar", systemImage: "stop.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .disabled(!service.isRunning)

                    Button(role: .destructive) {
                        cancelRun()
                    } label: {
                        Label("Cancelar corrida", systemImage: "xmark.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .disabled(!service.isRunning)
                }
            }
            .padding()
        }
        .navigationTitle("Proximidad")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Info") { showInfo = true }
            }
        }
        .sheet(isPresented: $showInfo) {
            SensorInfoSheetView(sensorType: .proximity)
        }
        .onDisappear {
            if service.isRunning {
                finishAndSaveRun(status: .cancelled, notes: "La corrida se detuvo al salir de la pantalla.")
            }
        }
    }

    private func startRun() {
        didSave = false
        saveErrorMessage = nil
        let run = SensorRun(sensorType: .proximity, title: "Prueba de proximidad", status: .running, notes: "Corrida iniciada")
        currentRun = run
        modelContext.insert(run)
        service.start()
    }

    private func finishAndSaveRun(status: RunStatus, notes: String) {
        guard let run = currentRun else { return }
        service.stop()
        let readings = service.capturedReadings
        for reading in readings {
            let sample = SensorSample(timestamp: reading.timestamp, kind: "proximity", payloadJSON: JSONHelper.stringify([
                "isNear": reading.isNear
            ]), run: run)
            modelContext.insert(sample)
            run.samples.append(sample)
        }
        let nearCount = readings.filter(\.isNear).count
        run.finish(status: status, notes: notes, summaryJSON: JSONHelper.stringify([
            "sampleCount": readings.count,
            "nearCount": nearCount,
            "farCount": readings.count - nearCount
        ]))
        do { try modelContext.save(); didSave = true } catch {
            saveErrorMessage = "No se pudo guardar la corrida: \(error.localizedDescription)"
        }
        currentRun = nil
        service.reset()
    }

    private func cancelRun() {
        guard let run = currentRun else { return }
        service.stop()
        modelContext.delete(run)
        do { try modelContext.save() } catch {
            saveErrorMessage = "No se pudo cancelar la corrida: \(error.localizedDescription)"
        }
        currentRun = nil
        service.reset()
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).monospacedDigit()
        }
    }
}
