import SwiftUI
import SwiftData

struct MagnetometerExerciseView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var service = MagnetometerService()

    @State private var currentRun: SensorRun?
    @State private var didSave = false
    @State private var saveErrorMessage: String?
    @State private var showInfo = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                statusCard
                liveValuesCard
                controlsCard
            }
            .padding()
        }
        .navigationTitle("Magnetómetro")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Info") { showInfo = true }
            }
        }
        .sheet(isPresented: $showInfo) {
            SensorInfoSheetView(sensorType: .magnetometer)
        }
        .onDisappear {
            if service.isRunning {
                finishAndSaveRun(status: .cancelled, notes: "La corrida se detuvo al salir de la pantalla.")
            }
        }
    }

    private var statusCard: some View {
        CardSection("Estado") {
            infoRow("Disponible", service.isAvailable ? "Sí" : "No")
            infoRow("Corriendo", service.isRunning ? "Sí" : "No")
            infoRow("Muestras", "\(service.capturedReadings.count)")

            if let error = service.errorMessage {
                errorText(error)
            }
            if let saveErrorMessage {
                errorText(saveErrorMessage)
            }
            if didSave {
                successText("Corrida guardada correctamente.")
            }
        }
    }

    private var liveValuesCard: some View {
        CardSection("Lectura en vivo") {
            if let reading = service.latestReading {
                infoRow("X", String(format: "%.4f μT", reading.x))
                infoRow("Y", String(format: "%.4f μT", reading.y))
                infoRow("Z", String(format: "%.4f μT", reading.z))
                infoRow("Magnitud", String(format: "%.4f μT", reading.magnitude))
            } else {
                secondaryText("Todavía no hay lecturas.")
            }
        }
    }

    private var controlsCard: some View {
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

    private func startRun() {
        didSave = false
        saveErrorMessage = nil

        let run = SensorRun(sensorType: .magnetometer, title: "Prueba de magnetómetro", status: .running, notes: "Corrida iniciada")
        currentRun = run
        modelContext.insert(run)
        service.start(updateInterval: 0.2)
    }

    private func finishAndSaveRun(status: RunStatus, notes: String) {
        guard let run = currentRun else { return }
        service.stop()
        let readings = service.capturedReadings

        for reading in readings {
            let sample = SensorSample(
                timestamp: reading.timestamp,
                kind: "reading",
                payloadJSON: JSONHelper.stringify([
                    "x": reading.x,
                    "y": reading.y,
                    "z": reading.z,
                    "magnitude": reading.magnitude
                ]),
                run: run
            )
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
        do {
            try modelContext.save()
        } catch {
            saveErrorMessage = "No se pudo cancelar la corrida: \(error.localizedDescription)"
        }
        currentRun = nil
        service.reset()
    }

    private func buildSummaryJSON(from readings: [MagnetometerReading]) -> String {
        guard !readings.isEmpty else {
            return JSONHelper.stringify(["sampleCount": 0])
        }
        let magnitudes = readings.map(\.magnitude)
        let avgMagnitude = magnitudes.reduce(0, +) / Double(magnitudes.count)
        let maxMagnitude = magnitudes.max() ?? 0
        let minMagnitude = magnitudes.min() ?? 0
        let durationSeconds = (readings.last?.timestamp.timeIntervalSince(readings.first?.timestamp ?? .now)) ?? 0
        return JSONHelper.stringify([
            "sampleCount": readings.count,
            "avgMagnitude": avgMagnitude,
            "maxMagnitude": maxMagnitude,
            "minMagnitude": minMagnitude,
            "durationSeconds": durationSeconds
        ])
    }
}

private extension MagnetometerExerciseView {
    func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).monospacedDigit()
        }
        .font(.subheadline)
    }

    func errorText(_ value: String) -> some View {
        Text(value).font(.subheadline).foregroundStyle(.red)
    }

    func successText(_ value: String) -> some View {
        Text(value).font(.subheadline).foregroundStyle(.green)
    }

    func secondaryText(_ value: String) -> some View {
        Text(value).foregroundStyle(.secondary)
    }
}


