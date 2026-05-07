import SwiftUI
import SwiftData
import CoreLocation

struct LocationExerciseView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var service = LocationService()

    @State private var currentRun: SensorRun?
    @State private var didSave = false
    @State private var saveErrorMessage: String?
    @State private var showInfo = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                statusCard
                permissionCard
                liveValuesCard
                controlsCard
                notesCard
            }
            .padding()
        }
        .navigationTitle("Ubicación")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Info") { showInfo = true }
            }
        }
        .sheet(isPresented: $showInfo) {
            SensorInfoSheetView(sensorType: .location)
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

    private var permissionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Permisos")
                .font(.headline)

            infoRow("Autorización", authorizationLabel(service.authorizationStatus))

            if service.authorizationStatus == .notDetermined {
                Button("Solicitar permiso") {
                    service.requestPermissionIfNeeded()
                }
                .buttonStyle(.borderedProminent)
            }

            if service.isDenied {
                Text("La ubicación fue denegada o restringida. Debes habilitarla en Configuración.")
                    .foregroundStyle(.orange)
                    .font(.subheadline)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var liveValuesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Lectura en vivo")
                .font(.headline)

            if let reading = service.latestReading {
                infoRow("Latitud", String(format: "%.6f", reading.latitude))
                infoRow("Longitud", String(format: "%.6f", reading.longitude))
                infoRow("Altitud", String(format: "%.2f m", reading.altitude))
                infoRow("Precisión H", String(format: "%.2f m", reading.horizontalAccuracy))
                infoRow("Precisión V", String(format: "%.2f m", reading.verticalAccuracy))
                infoRow("Velocidad", reading.speed >= 0 ? String(format: "%.2f m/s", reading.speed) : "N/A")
                infoRow("Curso", reading.course >= 0 ? String(format: "%.2f°", reading.course) : "N/A")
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
            .disabled(service.isRunning || !service.isAuthorized)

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

            Text("Solicita permiso de ubicación, obtiene lecturas GPS y guarda una corrida con sus muestras y un resumen estadístico.")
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
            sensorType: .location,
            title: "Prueba de ubicación",
            status: .running,
            notes: "Corrida iniciada"
        )

        currentRun = run
        modelContext.insert(run)

        service.start()
    }

    private func finishAndSaveRun(status: RunStatus, notes: String) {
        guard let run = currentRun else { return }

        service.stop()

        let readings = service.capturedReadings

        for reading in readings {
            let sample = SensorSample(
                timestamp: reading.timestamp,
                kind: "locationPoint",
                payloadJSON: JSONHelper.stringify([
                    "latitude": reading.latitude,
                    "longitude": reading.longitude,
                    "altitude": reading.altitude,
                    "horizontalAccuracy": reading.horizontalAccuracy,
                    "verticalAccuracy": reading.verticalAccuracy,
                    "speed": reading.speed,
                    "course": reading.course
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

    private func buildSummaryJSON(from readings: [LocationReading]) -> String {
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

        let avgHorizontalAccuracy = readings.map(\.horizontalAccuracy).reduce(0, +) / Double(readings.count)
        let maxAltitude = readings.map(\.altitude).max() ?? 0
        let minAltitude = readings.map(\.altitude).min() ?? 0

        var totalDistance: Double = 0
        if readings.count > 1 {
            for index in 1..<readings.count {
                let prev = CLLocation(latitude: readings[index - 1].latitude, longitude: readings[index - 1].longitude)
                let curr = CLLocation(latitude: readings[index].latitude, longitude: readings[index].longitude)
                totalDistance += curr.distance(from: prev)
            }
        }

        return JSONHelper.stringify([
            "sampleCount": readings.count,
            "durationSeconds": durationSeconds,
            "avgHorizontalAccuracy": avgHorizontalAccuracy,
            "maxAltitude": maxAltitude,
            "minAltitude": minAltitude,
            "totalDistanceMeters": totalDistance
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
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
        }
        .font(.subheadline)
    }
}
