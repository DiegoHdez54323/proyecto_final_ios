import SwiftUI
import SwiftData

struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SensorRun.startedAt, order: .reverse) private var runs: [SensorRun]

    var body: some View {
        List {
            if runs.isEmpty {
                ContentUnavailableView(
                    "Sin corridas todavía",
                    systemImage: "clock.badge.questionmark",
                    description: Text("Cuando ejecutes un ejercicio de sensor, aparecerá aquí.")
                )
                .listRowBackground(Color.clear)
            } else {
                ForEach(runs) { run in
                    NavigationLink {
                        RunDetailView(run: run)
                    } label: {
                        RunHistoryRow(run: run)
                    }
                }
                .onDelete(perform: deleteRuns)
            }
        }
        .navigationTitle("Historial")
    }

    private func deleteRuns(offsets: IndexSet) {
        for index in offsets {
            let run = runs[index]
            MediaFileManager.delete(fileName: run.mediaFileName)
            modelContext.delete(run)
        }

        do {
            try modelContext.save()
        } catch {
            print("Error borrando corridas: \(error)")
        }
    }
}

private struct RunHistoryRow: View {
    let run: SensorRun

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(run.title)
                .font(.headline)

            HStack {
                Text(run.sensorType.displayName)
                Spacer()
                Text(run.status.rawValue)
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)

            HStack {
                Text(run.startedAt.formatted(date: .abbreviated, time: .shortened))
                Spacer()
                if run.mediaType == "image" {
                    Image(systemName: "photo")
                } else if run.mediaType == "audio" {
                    Image(systemName: "waveform")
                }
                Text("Muestras: \(run.sampleCount)")
            }
            .font(.caption)
            .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }
}
