import SwiftUI
import SwiftData

struct DeviceMotionExerciseView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var service = DeviceMotionService()

    @State private var currentRun: SensorRun?
    @State private var didSave = false
    @State private var saveErrorMessage: String?
    @State private var showInfo = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                statusCard
                attitudeCard
                gravityCard
                userAccelerationCard
                rotationRateCard
                controlsCard
            }
            .padding()
        }
        .navigationTitle("Device Motion")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Info") { showInfo = true }
            }
        }
        .sheet(isPresented: $showInfo) {
            SensorInfoSheetView(sensorType: .deviceMotion)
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

    private var attitudeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Attitude")
                .font(.headline)

            if let reading = service.latestReading {
                infoRow("Pitch", String(format: "%.4f rad", reading.pitch))
                infoRow("Roll", String(format: "%.4f rad", reading.roll))
                infoRow("Yaw", String(format: "%.4f rad", reading.yaw))
            } else {
                Text("Todavía no hay lecturas.")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var gravityCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Gravity")
                .font(.headline)

            if let reading = service.latestReading {
                infoRow("X", String(format: "%.4f g", reading.gravityX))
                infoRow("Y", String(format: "%.4f g", reading.gravityY))
                infoRow("Z", String(format: "%.4f g", reading.gravityZ))
            } else {
                Text("Todavía no hay lecturas.")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private var userAccelerationCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("User Acceleration")
                .font(.headline)

            if let reading = service.latestReading {
                infoRow("X", String(format: "%.4f g", reading.userAccX))
                infoRow("Y", String(format: "%.4f g", reading.userAccY))
                infoRow("Z", String(format: "%.4f g", reading.userAccZ))
            } else {
                Text("Todavía no hay lecturas.")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private var rotationRateCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Rotation Rate")
                .font(.headline)

            if let reading = service.latestReading {
                infoRow("X", String(format: "%.4f rad/s", reading.rotationX))
                infoRow("Y", String(format: "%.4f rad/s", reading.rotationY))
                infoRow("Z", String(format: "%.4f rad/s", reading.rotationZ))
            } else {
                Text("Todavía no hay lecturas.")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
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

    private func startRun() {
        didSave = false
        saveErrorMessage = nil

        let run = SensorRun(
            sensorType: .deviceMotion,
            title: "Prueba de Device Motion",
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
                    "pitch": reading.pitch,
                    "roll": reading.roll,
                    "yaw": reading.yaw,
                    "gravityX": reading.gravityX,
                    "gravityY": reading.gravityY,
                    "gravityZ": reading.gravityZ,
                    "userAccX": reading.userAccX,
                    "userAccY": reading.userAccY,
                    "userAccZ": reading.userAccZ,
                    "rotationX": reading.rotationX,
                    "rotationY": reading.rotationY,
                    "rotationZ": reading.rotationZ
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

    private func buildSummaryJSON(from readings: [DeviceMotionReading]) -> String {
        guard !readings.isEmpty else {
            return JSONHelper.stringify([
                "sampleCount": 0
            ])
        }

        let durationSeconds: Double
        if let first = readings.first?.timestamp,
           let last = readings.last?.timestamp {
            durationSeconds = last.timeIntervalSince(first)
        } else {
            durationSeconds = 0
        }

        let avgPitch = readings.map(\.pitch).reduce(0, +) / Double(readings.count)
        let avgRoll = readings.map(\.roll).reduce(0, +) / Double(readings.count)
        let avgYaw = readings.map(\.yaw).reduce(0, +) / Double(readings.count)

        return JSONHelper.stringify([
            "sampleCount": readings.count,
            "durationSeconds": durationSeconds,
            "avgPitch": avgPitch,
            "avgRoll": avgRoll,
            "avgYaw": avgYaw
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
