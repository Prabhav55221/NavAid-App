//
//  Constants.swift
//  NavAid
//
//  App-wide constants
//

import SwiftUI

struct AppColors {
    // Beautiful Pastel Color Palette
    static let pastelBlue = Color(hex: "A8DAFF")        // Start Trip - soft blue
    static let pastelGreen = Color(hex: "B4E7CE")       // Scene Understanding - soft green
    static let pastelOrange = Color(hex: "FFD9A8")      // Repeat - soft orange
    static let pastelRed = Color(hex: "FFB3BA")         // Stop Trip - soft red
    static let pastelPurple = Color(hex: "D4C5F9")      // Deep Analyze - soft purple
    static let pastelMint = Color(hex: "C5F9E8")        // Alternative - soft mint
    static let pastelPeach = Color(hex: "FFD4C5")       // Alternative - soft peach

    // Background & Text (maintained for accessibility)
    static let background = Color.black
    static let textOnPastel = Color.black               // Dark text on pastel backgrounds
    static let textOnDark = Color.white

    // Legacy colors (kept for backward compatibility)
    static let primary = Color(hex: "0061FF")
    static let primaryLight = Color(hex: "3384FF")
    static let primaryDark = Color(hex: "004ACC")
    static let primaryUltraDark = Color(hex: "00368F")
    static let success = Color(hex: "00C853")
    static let warning = Color(hex: "FFB300")
    static let danger = Color(hex: "E53935")
}

struct AppFonts {
    static let title = Font.system(size: 48, weight: .bold)
    static let buttonLabel = Font.system(size: 28, weight: .semibold)
    static let body = Font.system(size: 20, weight: .regular)
    static let caption = Font.system(size: 16, weight: .light)
}

struct AppStrings {
    static let appName = "NavAid"

    // Home Screen
    static let settings = "Settings"
    static let startTrip = "Start Trip"
    static let sceneUnderstanding = "Scene Understanding"

    // InTrip Screen
    static let repeatInstruction = "Repeat"
    static let stopTrip = "Stop Trip"
    static let deepAnalyze = "Deep Analyze"
    static let sceneUnderstandingTrip = "Scene Understanding"

    // Audio Messages
    static let welcomeMessage = "NavAid - Navigation Assistant. Settings button on top right - tap to set up your profile if you are a first time user. Two main buttons available: Start Trip, and Scene Understanding."

    static let tripStartMessage = "Trip started. Four buttons available. Top left: Repeat Last Instruction. Top right: Stop Trip. Bottom left: Deep Analyze for crosswalks. Bottom right: Scene Understanding."

    static let tripEndMessage = "Trip ended. Welcome back."
}

// Color extension for hex colors
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
