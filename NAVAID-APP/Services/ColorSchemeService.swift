///
//  ColorSchemeService.swift
//  NavAid
//
//  Service for AI-powered color scheme generation based on user's colorblindness
//

import Foundation
import SwiftUI

class ColorSchemeService {
    private let baseURL = "http://localhost:8000"

    // MARK: - Generate Personalized Color Scheme

    func generateColorScheme(colorblindDescription: String) async throws -> NavAidColorScheme {
        let url = URL(string: "\(baseURL)/api/generate-color-scheme")!

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "colorblind_description": colorblindDescription,
            "demo_mode": "IOS"  // Enforce Gemini 2.5 Flash on backend
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw APIError.invalidResponse
        }

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(NavAidColorScheme.self, from: data)
    }

    // MARK: - Save/Load from UserDefaults

    func saveColorScheme(_ scheme: NavAidColorScheme) {
        if let encoded = try? JSONEncoder().encode(scheme) {
            UserDefaults.standard.set(encoded, forKey: "navaid_color_scheme")
            print("✅ Saved color scheme to UserDefaults")
        }
    }

    func loadColorScheme() -> NavAidColorScheme? {
        guard let data = UserDefaults.standard.data(forKey: "navaid_color_scheme"),
              let scheme = try? JSONDecoder().decode(NavAidColorScheme.self, from: data) else {
            return nil
        }
        return scheme
    }

    func clearColorScheme() {
        UserDefaults.standard.removeObject(forKey: "navaid_color_scheme")
    }
}

// MARK: - Color Scheme Model

struct NavAidColorScheme: Codable {
    let startButton: String
    let pauseButton: String
    let endButton: String
    let sceneButton: String
    let deepAnalyzeButton: String

    // Convert hex strings to SwiftUI Colors
    var startColor: Color {
        Color(hex: startButton)
    }

    var pauseColor: Color {
        Color(hex: pauseButton)
    }

    var endColor: Color {
        Color(hex: endButton)
    }

    var sceneColor: Color {
        Color(hex: sceneButton)
    }

    var deepAnalyzeColor: Color {
        Color(hex: deepAnalyzeButton)
    }

    // Default scheme (purple theme)
    static let `default` = NavAidColorScheme(
        startButton: "#8B5CF6",
        pauseButton: "#F59E0B",
        endButton: "#EF4444",
        sceneButton: "#10B981",
        deepAnalyzeButton: "#10B981"
    )
}
