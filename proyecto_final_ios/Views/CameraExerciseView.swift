import SwiftUI
import SwiftData

struct CameraExerciseView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var service = CameraService()

    @State private var currentRun: SensorRun?
    @State private var didSave = false
    @State private var saveErrorMessage: String?
    @State private var showInfo = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                CardSection("Estado") {
                    infoRow("Permiso", service.permissionGranted ? "Concedido" : "Pendiente / Denegado")
                    infoRow("Sesión", service.isRunning ? "Activa" : "Inactiva")
                    infoRow("Foto capturada", service.capturedImageData == nil ? "No" : "Sí")
                    if let error = service.errorMessage { Text(error).foregroundStyle(.red) }
                    if let saveErrorMessage { Text(saveErrorMessage).foregroundStyle(.red) }
                    if didSave { Text("Corrida guardada correctamente.").foregroundStyle(.green) }
                }

                CardSection("Vista previa") {
                    if service.permissionGranted && service.isConfigured {
                        CameraPreviewView(session: service.session)
                            .frame(height: 260)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else {
                        Text("Solicita permiso para mostrar la cámara.").foregroundStyle(.secondary)
                    }
                }

                if let image = service.capturedImage {
                    CardSection("Última captura") {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }

                CardSection("Controles") {
                    Button("Solicitar permiso") {
                        Task {
                            await service.requestPermission()
                            service.configureSession()
                            service.startSession()
                        }
                    }
                    .buttonStyle(.borderedProminent)

                    Button {
                        startRunIfNeeded()
                        Task { await service.capturePhoto() }
                    } label: {
                        Label("Tomar foto", systemImage: "camera.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!service.permissionGranted || !service.isConfigured)

                    Button {
                        finishAndSaveRun(status: .completed, notes: "Corrida finalizada manualmente.")
                    } label: {
                        Label("Guardar corrida", systemImage: "square.and.arrow.down")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .disabled(currentRun == nil || service.capturedImageData == nil)

                    Button(role: .destructive) {
                        cancelRun()
                    } label: {
                        Label("Cancelar corrida", systemImage: "xmark.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .disabled(currentRun == nil)
                }
            }
            .padding()
        }
        .navigationTitle("Cámara")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Info") { showInfo = true }
            }
        }
        .sheet(isPresented: $showInfo) {
            SensorInfoSheetView(sensorType: .camera)
        }
        .onAppear {
            Task {
                await service.requestPermission()
                service.configureSession()
                service.startSession()
            }
        }
        .onDisappear {
            service.stopSession()
            if currentRun != nil {
                finishAndSaveRun(status: .cancelled, notes: "La corrida se detuvo al salir de la pantalla.")
            }
        }
    }

    private func startRunIfNeeded() {
        didSave = false
        saveErrorMessage = nil
        guard currentRun == nil else { return }
        let run = SensorRun(sensorType: .camera, title: "Prueba de cámara", status: .running, notes: "Corrida iniciada")
        currentRun = run
        modelContext.insert(run)
    }

    private func finishAndSaveRun(status: RunStatus, notes: String) {
        guard let run = currentRun else { return }

        var savedFileName = ""
        if let imageData = service.capturedImageData {
            do {
                savedFileName = try MediaFileManager.save(data: imageData, kind: .image, fileExtension: "jpg")
                run.mediaType = "image"
                run.mediaFileName = savedFileName
            } catch {
                saveErrorMessage = "No se pudo guardar la imagen: \(error.localizedDescription)"
            }
        }

        if !savedFileName.isEmpty {
            let sample = SensorSample(timestamp: .now, kind: "photoCapture", payloadJSON: JSONHelper.stringify([
                "imageFileName": savedFileName
            ]), run: run)
            modelContext.insert(sample)
            run.samples.append(sample)
        }

        run.finish(status: status, notes: notes, summaryJSON: JSONHelper.stringify([
            "hasPhoto": !savedFileName.isEmpty,
            "imageFileName": savedFileName
        ]))

        do {
            try modelContext.save()
            didSave = true
        } catch {
            saveErrorMessage = "No se pudo guardar la corrida: \(error.localizedDescription)"
        }
        currentRun = nil
        service.resetCapture()
    }

    private func cancelRun() {
        guard let run = currentRun else { return }
        modelContext.delete(run)
        do { try modelContext.save() } catch {
            saveErrorMessage = "No se pudo cancelar la corrida: \(error.localizedDescription)"
        }
        currentRun = nil
        service.resetCapture()
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).monospacedDigit()
        }
    }
}
