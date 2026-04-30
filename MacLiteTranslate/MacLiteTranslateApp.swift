//
//  MacLiteTranslateApp.swift
//  MacLiteTranslate
//
//  Created by SKLECTOP10 on 2026/4/30.
//

import SwiftUI

@main
struct MacLiteTranslateApp: App {
    @StateObject private var settings = AppSettings()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settings)
                .frame(minWidth: 820, minHeight: 680)
        }
        .windowResizability(.contentSize)

        Settings {
            SettingsView()
                .environmentObject(settings)
                .frame(width: 560)
        }
    }
}
