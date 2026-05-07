import SwiftUI

struct SplashScreenView: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [.blue.opacity(0.8), .purple.opacity(0.8)],
                           startPoint: .topLeading,
                           endPoint: .bottomTrailing)
            VStack(spacing: 16) {
                Image(systemName: "sensor.tag.radiowaves.forward")
                    .font(.system(size: 64))
                    .foregroundStyle(.white)
                Text("Sensor Lab")
                    .font(.largeTitle.bold())
                    .foregroundStyle(.white)
                Text("Preparando sensores…")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.9))
            }
        }
        .ignoresSafeArea()
    }
}
