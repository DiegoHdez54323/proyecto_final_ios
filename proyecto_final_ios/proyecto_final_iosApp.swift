//
//  proyecto_final_iosApp.swift
//  proyecto_final_ios
//
//  Created by alumno on 21/04/26.
//

import SwiftUI
import SwiftData

@main
struct proyecto_final_iosApp: App {
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView()
                    .opacity(showSplash ? 0 : 1)

                if showSplash {
                    SplashScreenView()
                        .transition(.opacity)
                }
            }
            .task {
                try? await Task.sleep(for: .seconds(1.8))
                withAnimation(.easeOut(duration: 0.35)) {
                    showSplash = false
                }
            }
        }
        .modelContainer(for: [SensorRun.self, SensorSample.self, AppSettings.self])
    }
}
