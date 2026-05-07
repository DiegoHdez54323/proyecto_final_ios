import SwiftUI

struct SensorDetailView: View {
    let sensorType: SensorType

    private var item: SensorCatalogItem? {
        SensorCatalog.item(for: sensorType)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerCard
                infoCard
                actionCard
            }
            .padding()
        }
        .navigationTitle(item?.title ?? sensorType.displayName)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(item?.title ?? sensorType.displayName,
                  systemImage: item?.icon ?? "sensor")
                .font(.title2.bold())

            Text(item?.subtitle ?? sensorType.shortDescription)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Información")
                .font(.headline)

            infoRow(title: "Sensor", value: sensorType.displayName)
            infoRow(title: "Categoría", value: item?.category ?? "General")
            infoRow(title: "Permisos", value: item?.requiresPermission == true ? "Sí requiere" : "No requiere")
            infoRow(title: "Estado actual", value: "Listo para prueba")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private var actionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ejercicio")
                .font(.headline)

            Text("Puedes iniciar una prueba del sensor y guardar una corrida localmente en la base de datos.")
                .foregroundStyle(.secondary)

            destinationLink
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder
    private var destinationLink: some View {
        switch sensorType {
        case .accelerometer:
            NavigationLink { AccelerometerExerciseView() } label: { actionLabel }
                .buttonStyle(.borderedProminent)
        case .gyroscope:
            NavigationLink { GyroscopeExerciseView() } label: { actionLabel }
                .buttonStyle(.borderedProminent)
        case .magnetometer:
            NavigationLink { MagnetometerExerciseView() } label: { actionLabel }
                .buttonStyle(.borderedProminent)
        case .deviceMotion:
            NavigationLink { DeviceMotionExerciseView() } label: { actionLabel }
                .buttonStyle(.borderedProminent)
        case .location:
            NavigationLink { LocationExerciseView() } label: { actionLabel }
                .buttonStyle(.borderedProminent)
        case .heading:
            NavigationLink { HeadingExerciseView() } label: { actionLabel }
                .buttonStyle(.borderedProminent)
        case .barometer:
            NavigationLink { BarometerExerciseView() } label: { actionLabel }
                .buttonStyle(.borderedProminent)
        case .proximity:
            NavigationLink { ProximityExerciseView() } label: { actionLabel }
                .buttonStyle(.borderedProminent)
        case .microphone:
            NavigationLink { MicrophoneExerciseView() } label: { actionLabel }
                .buttonStyle(.borderedProminent)
        case .camera:
            NavigationLink { CameraExerciseView() } label: { actionLabel }
                .buttonStyle(.borderedProminent)
        }
    }

    private var actionLabel: some View {
        Label("Iniciar ejercicio", systemImage: "play.fill")
            .frame(maxWidth: .infinity)
    }

    private func infoRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }
}
