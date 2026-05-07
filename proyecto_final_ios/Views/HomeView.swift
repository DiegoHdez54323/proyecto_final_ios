import SwiftUI

struct HomeView: View {
    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink {
                        HistoryView()
                    } label: {
                        Label("Historial de corridas", systemImage: "clock.arrow.circlepath")
                    }
                }

                ForEach(SensorCatalog.grouped, id: \.category) { group in
                    Section(group.category) {
                        ForEach(group.items) { item in
                            NavigationLink(value: item.sensorType) {
                                SensorRowView(item: item)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Sensor Lab")
            .navigationDestination(for: SensorType.self) { sensorType in
                SensorDetailView(sensorType: sensorType)
            }
        }
    }
}

private struct SensorRowView: View {
    let item: SensorCatalogItem

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: item.icon)
                .frame(width: 28)
                .font(.title3)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.headline)

                Text(item.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if item.requiresPermission {
                Image(systemName: "lock.shield")
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
