///
//  GeminiAPIService.swift
//  NavAid
//
//  Service for Gemini API calls with all three prompts
//

import Foundation

class GeminiAPIService {
    private let baseURL = "http://localhost:8000" // Python backend

    // MARK: - Hazard Detection (v3.0)

    func detectHazards(imagePath: String) async throws -> HazardResponse {
        let url = URL(string: "\(baseURL)/api/hazard-detection")!

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "image_path": imagePath,
            "personalization_enabled": true,  // Always enabled in app
            "demo_mode": "IOS"  // Enforce Gemini 2.5 Flash on backend
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw APIError.invalidResponse
        }

        let decoder = JSONDecoder()
        return try decoder.decode(HazardResponse.self, from: data)
    }

    // MARK: - Scene Understanding

    func analyzeScene(imagePath: String) async throws -> SceneUnderstandingResponse {
        let url = URL(string: "\(baseURL)/api/scene-understanding")!

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "image_path": imagePath,
            "personalization_enabled": true,  // Always enabled in app
            "demo_mode": "IOS"  // Enforce Gemini 2.5 Flash on backend
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw APIError.invalidResponse
        }

        let decoder = JSONDecoder()
        return try decoder.decode(SceneUnderstandingResponse.self, from: data)
    }

    // MARK: - Navigation Guidance (v3.0 - Combined System)

    func getNavigationGuidance(navigationInstruction: String, imagePath: String) async throws -> NavigationGuidanceResponse {
        let url = URL(string: "\(baseURL)/api/navigation-guidance")!

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "navigation_instruction": navigationInstruction,
            "image_path": imagePath,
            "personalization_enabled": true,  // Always enabled in app
            "demo_mode": "IOS"  // Enforce Gemini 2.5 Flash on backend
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw APIError.invalidResponse
        }

        let decoder = JSONDecoder()
        return try decoder.decode(NavigationGuidanceResponse.self, from: data)
    }

    // MARK: - Deep Analyze Traffic Light

    func analyzeTrafficLight(imagePath: String) async throws -> DeepAnalyzeTrafficResponse {
        let url = URL(string: "\(baseURL)/api/deep-analyze-traffic")!

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "image_path": imagePath,
            "demo_mode": "IOS"  // Enforce Gemini 2.5 Flash on backend
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw APIError.invalidResponse
        }

        let decoder = JSONDecoder()
        return try decoder.decode(DeepAnalyzeTrafficResponse.self, from: data)
    }
}

enum APIError: Error {
    case invalidResponse
    case networkError
    case decodingError
}
