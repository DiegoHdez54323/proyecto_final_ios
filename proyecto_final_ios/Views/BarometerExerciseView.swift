import SwiftUI
import SwiftData

struct BarometerExerciseView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var service = BarometerService()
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
                    infoRow("Muestras", "\(service.capturedReadings.count)")
                    if let error = service.errorMessage { Text(error).foregroundStyle(.red) }
                    if let saveErrorMessage { Text(saveErrorMessage).foregroundStyle(.red) }
                    if didSave { Text("Corrida guardada correctamente.").foregroundStyle(.green) }
                }

                CardSection("Lectura en vivo") {
                    if let reading = service.latestReading {
                        infoRow("Presión", String(format: "%.3f kPa", reading.pressureKPA))
                        infoRow("Altitud relativa", String(format: "%.3f m", reading.relativeAltitudeMeters))
                    } else {
                        Text("Todavía no hay lecturas.").foregroundStyle(.secondary)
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
                    .disabled(service.isRunning || !service.isAvailable)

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
        .navigationTitle("Barómetro / Altitud")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Info") { showInfo = true }
            }
        }
        .sheet(isPresented: $showInfo) {
            SensorInfoSheetView(sensorType: .barometer)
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
        let run = SensorRun(sensorType: .barometer, title: "Prueba de barómetro", status: .running, notes: "Corrida iniciada")
        currentRun = run
        modelContext.insert(run)
        service.start()
    }

    private func finishAndSaveRun(status: RunStatus, notes: String) {
        guard let run = currentRun else { return }
        service.stop()
        let readings = service.capturedReadings
        for reading in readings {
            let sample = SensorSample(timestamp: reading.timestamp, kind: "barometer", payloadJSON: JSONHelper.stringify([
                "pressureKPA": reading.pressureKPA,
                "relativeAltitudeMeters": reading.relativeAltitudeMeters
            ]), run: run)
            modelContext.insert(sample)
            run.samples.append(sample)
        }
        run.finish(status: status, notes: notes, summaryJSON: buildSummaryJSON(from: readings))
        do {
            try modelContext.save()
            didSave = true
        } catch {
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

    private func buildSummaryJSON(from readings: [BarometerReading]) -> String {
        guard !readings.isEmpty else { return JSONHelper.stringify(["sampleCount": 0]) }
        let duration = readings.last?.timestamp.timeIntervalSince(readings.first?.timestamp ?? .now) ?? 0
        let pressures = readings.map(\.pressureKPA)
        let altitudes = readings.map(\.relativeAltitudeMeters)
        return JSONHelper.stringify([
            "sampleCount": readings.count,
            "durationSeconds": duration,
            "avgPressureKPA": pressures.reduce(0, +) / Double(pressures.count),
            "maxPressureKPA": pressures.max() ?? 0,
            "minPressureKPA": pressures.min() ?? 0,
            "maxRelativeAltitudeMeters": altitudes.max() ?? 0,
            "minRelativeAltitudeMeters": altitudes.min() ?? 0
        ])
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).monospacedDigit()
        }
    }
}
