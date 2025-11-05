//
//  HazardResponse.swift
//  NavAid
//
//  Data models for Gemini API responses
//

import Foundation

// MARK: - Hazard Detection Response (v3.0)

struct HazardResponse: Codable {
    let hazardDetected: Bool
    let numHazards: Int
    let hazardTypes: [String]
    let oneSentence: String
    let evasiveSuggestion: String
    let bearing: String
    let proximity: String
    let confidence: Double
    let notes: String?
    let hapticRecommendation: String
    let trafficLightDetected: Bool
    let trafficLightInfo: TrafficLightInfo?

    enum CodingKeys: String, CodingKey {
        case hazardDetected = "hazard_detected"
        case numHazards = "num_hazards"
        case hazardTypes = "hazard_types"
        case oneSentence = "one_sentence"
        case evasiveSuggestion = "evasive_suggestion"
        case bearing
        case proximity
        case confidence
        case notes
        case hapticRecommendation = "haptic_recommendation"
        case trafficLightDetected = "traffic_light_detected"
        case trafficLightInfo = "traffic_light_info"
    }

    // Custom decoder to provide default value for missing haptic_recommendation
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        hazardDetected = try container.decode(Bool.self, forKey: .hazardDetected)
        numHazards = try container.decode(Int.self, forKey: .numHazards)
        hazardTypes = try container.decode([String].self, forKey: .hazardTypes)
        oneSentence = try container.decode(String.self, forKey: .oneSentence)
        evasiveSuggestion = try container.decode(String.self, forKey: .evasiveSuggestion)
        bearing = try container.decode(String.self, forKey: .bearing)
        proximity = try container.decode(String.self, forKey: .proximity)
        confidence = try container.decode(Double.self, forKey: .confidence)
        notes = try container.decodeIfPresent(String.self, forKey: .notes)
        trafficLightDetected = try container.decode(Bool.self, forKey: .trafficLightDetected)
        trafficLightInfo = try container.decodeIfPresent(TrafficLightInfo.self, forKey: .trafficLightInfo)

        // Provide default for haptic_recommendation if missing
        if let haptic = try? container.decode(String.self, forKey: .hapticRecommendation) {
            hapticRecommendation = haptic
        } else {
            // Default based on bearing and proximity
            let bearingValue = try container.decode(String.self, forKey: .bearing)
            let proximityValue = try container.decode(String.self, forKey: .proximity)

            if proximityValue.lowercased() == "near" {
                switch bearingValue.lowercased() {
                case "left":
                    hapticRecommendation = "left_haptic"
                case "right":
                    hapticRecommendation = "right_haptic"
                case "center":
                    hapticRecommendation = "full_haptic"
                default:
                    hapticRecommendation = "no_haptic"
                }
            } else {
                hapticRecommendation = "no_haptic"
            }
        }
    }
}

struct TrafficLightInfo: Codable {
    let approximateDistanceMeters: Int
    let description: String
    let requiresDeepAnalyze: Bool

    enum CodingKeys: String, CodingKey {
        case approximateDistanceMeters = "approximate_distance_meters"
        case description
        case requiresDeepAnalyze = "requires_deep_analyze"
    }
}

// MARK: - Scene Understanding Response

struct SceneUnderstandingResponse: Codable {
    let sceneType: String
    let landmarks: [String]
    let streetName: String?
    let directionFacing: String?
    let features: [String]
    let safetyNotes: String
    let oneSentenceSummary: String

    enum CodingKeys: String, CodingKey {
        case sceneType = "scene_type"
        case landmarks
        case streetName = "street_name"
        case directionFacing = "direction_facing"
        case features
        case safetyNotes = "safety_notes"
        case oneSentenceSummary = "one_sentence_summary"
    }
}

// MARK: - Deep Analyze Traffic Response

struct DeepAnalyzeTrafficResponse: Codable {
    let lightStatus: String
    let pedestrianSignal: String
    let countdownTimerSeconds: Int?
    let adjustedCrossingTime: Int?
    let safeToCross: Bool
    let instruction: String
    let confidence: Double
    let notes: String

    enum CodingKeys: String, CodingKey {
        case lightStatus = "light_status"
        case pedestrianSignal = "pedestrian_signal"
        case countdownTimerSeconds = "countdown_timer_seconds"
        case adjustedCrossingTime = "adjusted_crossing_time"
        case safeToCross = "safe_to_cross"
        case instruction
        case confidence
        case notes
    }
}

// MARK: - Navigation Guidance Response (v3.0 - Combined System)

struct NavigationGuidanceResponse: Codable {
    let hazardDetected: Bool
    let hazardGuidance: String
    let hapticRecommendation: String
    let navigationInstruction: String
    let trafficLightDetected: Bool
    let trafficLightInfo: TrafficLightInfo?
    let confidence: Double
    let notes: String

    enum CodingKeys: String, CodingKey {
        case hazardDetected = "hazard_detected"
        case hazardGuidance = "hazard_guidance"
        case hapticRecommendation = "haptic_recommendation"
        case navigationInstruction = "navigation_instruction"
        case trafficLightDetected = "traffic_light_detected"
        case trafficLightInfo = "traffic_light_info"
        case confidence
        case notes
    }
}

// MARK: - Direction Instruction

struct DirectionInstruction: Codable {
    let stepNumber: Int
    let instruction: String
    let distanceMeters: Int
    let durationSeconds: Int
    let maneuver: String
    let ttsText: String

    enum CodingKeys: String, CodingKey {
        case stepNumber = "step_number"
        case instruction
        case distanceMeters = "distance_meters"
        case durationSeconds = "duration_seconds"
        case maneuver
        case ttsText = "tts_text"
    }
}

struct SimulatedDirections: Codable {
    let tripMetadata: TripMetadata
    let instructions: [DirectionInstruction]

    enum CodingKeys: String, CodingKey {
        case tripMetadata = "trip_metadata"
        case instructions
    }
}

struct TripMetadata: Codable {
    let origin: String
    let destination: String
    let totalDistanceMeters: Int
    let estimatedDurationMinutes: Int
    let numSteps: Int

    enum CodingKeys: String, CodingKey {
        case origin
        case destination
        case totalDistanceMeters = "total_distance_meters"
        case estimatedDurationMinutes = "estimated_duration_minutes"
        case numSteps = "num_steps"
    }
}
