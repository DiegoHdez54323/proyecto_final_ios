
import SwiftUI
import SwiftData

struct AccelerometerExerciseView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var service = AccelerometerService()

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
                notesCard
            }
            .padding()
        }
        .navigationTitle("Acelerómetro")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Info") { showInfo = true }
            }
        }
        .sheet(isPresented: $showInfo) {
            SensorInfoSheetView(sensorType: .accelerometer)
        }
        .onDisappear {
            if service.isRunning {
                finishAndSaveRun(status: .cancelled, notes: "La corrida se detuvo al salir de la pantalla.")
            }
        }
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Estado")
                .font(.headline)

            infoRow("Disponible", service.isAvailable ? "Sí" : "No")
            infoRow("Corriendo", service.isRunning ? "Sí" : "No")
            infoRow("Muestras", "\(service.capturedReadings.count)")

            if let error = service.errorMessage {
                Text(error)
                    .font(.subheadline)
                    .foregroundStyle(.red)
            }

            if let saveErrorMessage {
                Text(saveErrorMessage)
                    .font(.subheadline)
                    .foregroundStyle(.red)
            }

            if didSave {
                Text("Corrida guardada correctamente.")
                    .font(.subheadline)
                    .foregroundStyle(.green)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private var liveValuesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Lectura en vivo")
                .font(.headline)

            if let reading = service.latestReading {
                infoRow("X", String(format: "%.4f g", reading.x))
                infoRow("Y", String(format: "%.4f g", reading.y))
                infoRow("Z", String(format: "%.4f g", reading.z))
                infoRow("Magnitud", String(format: "%.4f g", reading.magnitude))
            } else {
                Text("Todavía no hay lecturas.")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var controlsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Controles")
                .font(.headline)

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
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private var notesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Qué hace esta prueba")
                .font(.headline)

            Text("Lee aceleración en los ejes X, Y y Z, muestra valores en vivo y guarda la corrida con un resumen y sus muestras.")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private func startRun() {
        didSave = false
        saveErrorMessage = nil

        let run = SensorRun(
            sensorType: .accelerometer,
            title: "Prueba de acelerómetro",
            status: .running,
            notes: "Corrida iniciada"
        )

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

        run.finish(
            status: status,
            notes: notes,
            summaryJSON: buildSummaryJSON(from: readings)
        )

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

    private func buildSummaryJSON(from readings: [AccelerometerReading]) -> String {
        guard !readings.isEmpty else {
            return JSONHelper.stringify([
                "sampleCount": 0
            ])
        }

        let magnitudes = readings.map(\.magnitude)
        let avgMagnitude = magnitudes.reduce(0, +) / Double(magnitudes.count)
        let maxMagnitude = magnitudes.max() ?? 0
        let minMagnitude = magnitudes.min() ?? 0

        let durationSeconds: Double
        if let first = readings.first?.timestamp,
           let last = readings.last?.timestamp {
            durationSeconds = last.timeIntervalSince(first)
        } else {
            durationSeconds = 0
        }

        return JSONHelper.stringify([
            "sampleCount": readings.count,
            "avgMagnitude": avgMagnitude,
            "maxMagnitude": maxMagnitude,
            "minMagnitude": minMagnitude,
            "durationSeconds": durationSeconds
        ])
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .monospacedDigit()
        }
        .font(.subheadline)
    }
}
