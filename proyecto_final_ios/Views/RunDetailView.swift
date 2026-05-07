import SwiftUI

struct RunDetailView: View {
    let run: SensorRun

    var body: some View {
        List {
            Section("General") {
                detailRow("Título", run.title)
                detailRow("Sensor", run.sensorType.displayName)
                detailRow("Estado", run.status.rawValue)
                detailRow("Inicio", run.startedAt.formatted(date: .abbreviated, time: .standard))
                detailRow("Fin", run.endedAt?.formatted(date: .abbreviated, time: .standard) ?? "—")
                detailRow("Muestras", "\(run.sampleCount)")
                detailRow("Duración", formattedDuration(run.duration))
            }

            if !run.mediaType.isEmpty && !run.mediaFileName.isEmpty {
                Section("Archivo guardado") {
                    detailRow("Tipo", run.mediaType)
                    detailRow("Archivo", run.mediaFileName)
                    RunMediaPreviewView(run: run)
                }
            }

            Section("Dispositivo") {
                detailRow("Modelo", run.deviceModel)
                detailRow("Sistema", "\(run.systemName) \(run.systemVersion)")
            }

            if !run.notes.isEmpty {
                Section("Notas") {
                    Text(run.notes)
                }
            }

            Section("Resumen JSON") {
                Text(run.summaryJSON)
                    .font(.system(.footnote, design: .monospaced))
                    .textSelection(.enabled)
            }

            Section("Muestras") {
                if run.samples.isEmpty {
                    Text("No hay muestras guardadas.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(run.samples.sorted(by: { $0.timestamp < $1.timestamp })) { sample in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(sample.kind)
                                .font(.headline)

                            Text(sample.timestamp.formatted(date: .omitted, time: .standard))
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Text(sample.payloadJSON)
                                .font(.system(.caption, design: .monospaced))
                                .textSelection(.enabled)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("Detalle")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func detailRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .multilineTextAlignment(.trailing)
        }
    }

    private func formattedDuration(_ duration: TimeInterval?) -> String {
        guard let duration else { return "—" }
        return String(format: "%.2f s", duration)
    }
}
