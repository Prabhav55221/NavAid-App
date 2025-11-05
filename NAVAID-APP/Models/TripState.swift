//
//  TripState.swift
//  NavAid
//
//  Trip state management
//

import Foundation

enum TripState {
    case idle
    case loading
    case active
    case paused
    case completed
}

enum HapticPattern {
    case leftObstacle      // 2 sharp taps (left side)
    case rightObstacle     // 2 sharp taps (right side)
    case frontObstacle     // 3 strong pulses (center)
    case trafficLight      // 3 long strong pulses (critical warning)
    case safeToCross       // 2 short gentle pulses (confirmation)
    case doNotCross        // 3 long strong pulses (danger)
    case navigationTurn    // 1 medium pulse (turn cue)
    case none
}

class CachedInstruction {
    var lastGoogleMapsInstruction: String?
    var lastGeminiInstruction: String?
    var timestamp: Date?

    func cache(mapsInstruction: String?, geminiInstruction: String?) {
        self.lastGoogleMapsInstruction = mapsInstruction
        self.lastGeminiInstruction = geminiInstruction
        self.timestamp = Date()
    }

    func getCombinedInstruction() -> String {
        var result = ""
        if let maps = lastGoogleMapsInstruction {
            result += "Navigation: \(maps). "
        }
        if let gemini = lastGeminiInstruction {
            result += "Hazard: \(gemini)."
        }
        return result.isEmpty ? "No previous instruction available." : result
    }
}
