import SwiftUI
import SwiftData

struct MicrophoneExerciseView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var service = MicrophoneService()
    @State private var currentRun: SensorRun?
    @State private var didSave = false
    @State private var saveErrorMessage: String?
    @State private var showInfo = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                CardSection("Estado") {
                    infoRow("Permiso", service.permissionGranted ? "Concedido" : "Pendiente / Denegado")
                    infoRow("Corriendo", service.isRunning ? "Sí" : "No")
                    infoRow("Muestras", "\(service.capturedReadings.count)")
                    infoRow("Archivo en el teléfono", service.savedRecordingURL == nil ? "No" : "Sí")
                    if let error = service.errorMessage { Text(error).foregroundStyle(.red) }
                    if let saveErrorMessage { Text(saveErrorMessage).foregroundStyle(.red) }
                    if didSave { Text("Corrida guardada correctamente.").foregroundStyle(.green) }
                }

                CardSection("Permisos") {
                    Button("Solicitar permiso") {
                        Task { await service.requestPermission() }
                    }
                    .buttonStyle(.borderedProminent)
                }

                CardSection("Lectura en vivo") {
                    if let reading = service.latestReading {
                        infoRow("Average", String(format: "%.2f dB", reading.averagePower))
                        infoRow("Peak", String(format: "%.2f dB", reading.peakPower))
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
                    .disabled(service.isRunning || !service.permissionGranted)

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
        .navigationTitle("Micrófono")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Info") { showInfo = true }
            }
        }
        .sheet(isPresented: $showInfo) {
            SensorInfoSheetView(sensorType: .microphone)
        }
        .onAppear {
            Task { await service.requestPermission() }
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
        let run = SensorRun(sensorType: .microphone, title: "Prueba de micrófono", status: .running, notes: "Corrida iniciada")
        currentRun = run
        modelContext.insert(run)
        service.start()
    }

    private func finishAndSaveRun(status: RunStatus, notes: String) {
        guard let run = currentRun else { return }
        service.stop()

        let readings = service.capturedReadings
        var savedFileName = ""

        if let recordingURL = service.recordingURL {
            do {
                savedFileName = try MediaFileManager.copyTemporaryFile(
                    from: recordingURL,
                    kind: .audio,
                    fileExtension: "m4a"
                )
                run.mediaType = "audio"
                run.mediaFileName = savedFileName
                try? FileManager.default.removeItem(at: recordingURL)
            } catch {
                saveErrorMessage = "No se pudo guardar el archivo de audio: \(error.localizedDescription)"
            }
        }

        for reading in readings {
            let sample = SensorSample(timestamp: reading.timestamp, kind: "audioLevel", payloadJSON: JSONHelper.stringify([
                "averagePower": reading.averagePower,
                "peakPower": reading.peakPower
            ]), run: run)
            modelContext.insert(sample)
            run.samples.append(sample)
        }

        let avgValues = readings.map(\.averagePower)
        let avgPower = avgValues.isEmpty ? 0 : avgValues.reduce(0, +) / Double(avgValues.count)
        let peakPower = readings.map(\.peakPower).max() ?? 0

        run.finish(status: status, notes: notes, summaryJSON: JSONHelper.stringify([
            "sampleCount": readings.count,
            "avgPower": avgPower,
            "peakPower": peakPower,
            "hasAudioFile": !savedFileName.isEmpty,
            "audioFileName": savedFileName,
            "savedInDocuments": service.savedRecordingURL != nil
        ]))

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
        if let recordingURL = service.recordingURL {
            try? FileManager.default.removeItem(at: recordingURL)
        }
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
