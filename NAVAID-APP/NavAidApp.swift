//
//  NavAidApp.swift
//  NavAid
//
//  Navigation Assistant for Visually Impaired
//

import SwiftUI

@main
struct NavAidApp: App {
    @StateObject private var tripViewModel = TripViewModel()

    var body: some Scene {
        WindowGroup {
            WelcomeView()
                .environmentObject(tripViewModel)
                .preferredColorScheme(.dark) // Black background for OLED
        }
    }
}
