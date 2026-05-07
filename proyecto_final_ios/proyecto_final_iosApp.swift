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

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [SensorRun.self, SensorSample.self, AppSettings.self])
    }
}
