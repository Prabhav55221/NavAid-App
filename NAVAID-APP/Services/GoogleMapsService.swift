///
//  GoogleMapsService.swift
//  NavAid
//
//  Service for Google Maps trip generation via backend
//

import Foundation

class GoogleMapsService {
    private let baseURL = "http://localhost:8000"

    // MARK: - Generate Trip from Voice Commands

    func generateTrip(origin: String, destination: String) async throws -> TripGenerationResponse {
        let url = URL(string: "\(baseURL)/api/generate-trip")!

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "origin": origin,
            "destination": destination,
            "mode": "walking",
            "use_cache": true,
            "demo_mode": "IOS"
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw APIError.invalidResponse
        }

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(TripGenerationResponse.self, from: data)
    }

    // MARK: - Get Trip History

    func getTripHistory() async throws -> [TripHistoryItem] {
        let url = URL(string: "\(baseURL)/api/trip-history")!

        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw APIError.invalidResponse
        }

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode([TripHistoryItem].self, from: data)
    }
}

// MARK: - Response Models

struct TripGenerationResponse: Codable {
    let origin: String
    let destination: String
    let distanceMeters: Int
    let durationSeconds: Int
    let numSteps: Int
    let steps: [TripStep]
    let fromCache: Bool
}

struct TripStep: Codable {
    let instruction: String
    let distanceMeters: Int
    let durationSeconds: Int
    let maneuver: String?
}

struct TripHistoryItem: Codable {
    let origin: String
    let destination: String
    let distanceMeters: Int
    let numSteps: Int
    let generatedAt: String
}
