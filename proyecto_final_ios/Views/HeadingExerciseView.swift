import SwiftUI
import SwiftData
import CoreLocation

struct HeadingExerciseView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var service = HeadingService()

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

                CardSection("Permisos") {
                    infoRow("Autorización", authorizationLabel(service.authorizationStatus))
                    if service.authorizationStatus == .notDetermined {
                        Button("Solicitar permiso") { service.requestPermissionIfNeeded() }
                            .buttonStyle(.borderedProminent)
                    }
                    if service.isDenied {
                        Text("La ubicación fue denegada o restringida. Debes habilitarla en Configuración.")
                            .foregroundStyle(.orange)
                    }
                }

                CardSection("Lectura en vivo") {
                    if let reading = service.latestReading {
                        infoRow("Heading magnético", String(format: "%.2f°", reading.magneticHeading))
                        infoRow("Heading verdadero", reading.trueHeading >= 0 ? String(format: "%.2f°", reading.trueHeading) : "N/A")
                        infoRow("Precisión", reading.accuracy >= 0 ? String(format: "%.2f°", reading.accuracy) : "N/A")
                        infoRow("X", String(format: "%.2f μT", reading.x))
                        infoRow("Y", String(format: "%.2f μT", reading.y))
                        infoRow("Z", String(format: "%.2f μT", reading.z))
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
                    .disabled(service.isRunning || !service.isAvailable || !service.isAuthorized)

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
        .navigationTitle("Brújula / Heading")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Info") { showInfo = true }
            }
        }
        .sheet(isPresented: $showInfo) {
            SensorInfoSheetView(sensorType: .heading)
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
        let run = SensorRun(sensorType: .heading, title: "Prueba de heading", status: .running, notes: "Corrida iniciada")
        currentRun = run
        modelContext.insert(run)
        service.start()
    }

    private func finishAndSaveRun(status: RunStatus, notes: String) {
        guard let run = currentRun else { return }
        service.stop()
        let readings = service.capturedReadings
        for reading in readings {
            let sample = SensorSample(timestamp: reading.timestamp, kind: "heading", payloadJSON: JSONHelper.stringify([
                "magneticHeading": reading.magneticHeading,
                "trueHeading": reading.trueHeading,
                "accuracy": reading.accuracy,
                "x": reading.x,
                "y": reading.y,
                "z": reading.z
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

    private func buildSummaryJSON(from readings: [HeadingReading]) -> String {
        guard !readings.isEmpty else { return JSONHelper.stringify(["sampleCount": 0]) }
        let duration = readings.last?.timestamp.timeIntervalSince(readings.first?.timestamp ?? .now) ?? 0
        let avgMag = readings.map(\.magneticHeading).reduce(0, +) / Double(readings.count)
        let avgTrue = readings.filter { $0.trueHeading >= 0 }.map(\.trueHeading)
        let avgTrueValue = avgTrue.isEmpty ? -1 : avgTrue.reduce(0, +) / Double(avgTrue.count)
        return JSONHelper.stringify([
            "sampleCount": readings.count,
            "durationSeconds": duration,
            "avgMagneticHeading": avgMag,
            "avgTrueHeading": avgTrueValue
        ])
    }

    private func authorizationLabel(_ status: CLAuthorizationStatus) -> String {
        switch status {
        case .notDetermined: return "No determinado"
        case .restricted: return "Restringido"
        case .denied: return "Denegado"
        case .authorizedAlways: return "Siempre"
        case .authorizedWhenInUse: return "Cuando se usa la app"
        @unknown default: return "Desconocido"
        }
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).monospacedDigit()
        }
    }
}
