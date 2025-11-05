///
//  HapticService.swift
//  NavAid
//
//  Haptic feedback service using CoreHaptics
//

import Foundation
import CoreHaptics
import UIKit

class HapticService {
    private var engine: CHHapticEngine?

    init() {
        prepareHaptics()
    }

    private func prepareHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            print("⚠️ Device doesn't support haptics")
            return
        }

        do {
            engine = try CHHapticEngine()
            try engine?.start()
            print("✅ Haptic engine started")
        } catch {
            print("❌ Failed to start haptic engine: \(error)")
        }
    }

    func playHaptic(_ pattern: HapticPattern) {
        guard let engine = engine else {
            // Fallback to basic haptics
            playBasicHaptic(pattern)
            return
        }

        do {
            let events = createHapticEvents(for: pattern)
            let hapticPattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: hapticPattern)
            try player.start(atTime: 0)
        } catch {
            print("❌ Failed to play haptic: \(error)")
            // Fallback
            playBasicHaptic(pattern)
        }
    }

    private func createHapticEvents(for pattern: HapticPattern) -> [CHHapticEvent] {
        var events: [CHHapticEvent] = []

        switch pattern {
        case .leftObstacle, .rightObstacle:
            // 2 sharp taps
            for i in 0..<2 {
                let time = Double(i) * 0.3
                let event = CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.8),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
                    ],
                    relativeTime: time
                )
                events.append(event)
            }

        case .frontObstacle, .trafficLight, .doNotCross:
            // 3 strong pulses
            for i in 0..<3 {
                let time = Double(i) * 0.5
                let event = CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
                    ],
                    relativeTime: time,
                    duration: 0.3
                )
                events.append(event)
            }

        case .safeToCross:
            // 2 gentle pulses
            for i in 0..<2 {
                let time = Double(i) * 0.2
                let event = CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.5),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
                    ],
                    relativeTime: time
                )
                events.append(event)
            }

        case .navigationTurn:
            // 1 medium pulse
            let event = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.7),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
                ],
                relativeTime: 0,
                duration: 0.4
            )
            events.append(event)

        case .none:
            break
        }

        return events
    }

    // Fallback for devices without CoreHaptics
    private func playBasicHaptic(_ pattern: HapticPattern) {
        let generator = UIImpactFeedbackGenerator(style: getImpactStyle(for: pattern))
        generator.prepare()

        let repeatCount = getRepeatCount(for: pattern)
        let interval = getInterval(for: pattern)

        for i in 0..<repeatCount {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * interval) {
                generator.impactOccurred()
            }
        }
    }

    private func getImpactStyle(for pattern: HapticPattern) -> UIImpactFeedbackGenerator.FeedbackStyle {
        switch pattern {
        case .leftObstacle, .rightObstacle:
            return .medium
        case .frontObstacle, .trafficLight, .doNotCross:
            return .heavy
        case .safeToCross:
            return .light
        case .navigationTurn:
            return .medium
        case .none:
            return .light
        }
    }

    private func getRepeatCount(for pattern: HapticPattern) -> Int {
        switch pattern {
        case .leftObstacle, .rightObstacle, .safeToCross:
            return 2
        case .frontObstacle, .trafficLight, .doNotCross:
            return 3
        case .navigationTurn:
            return 1
        case .none:
            return 0
        }
    }

    private func getInterval(for pattern: HapticPattern) -> Double {
        switch pattern {
        case .leftObstacle, .rightObstacle:
            return 0.3
        case .frontObstacle, .trafficLight, .doNotCross:
            return 0.5
        case .safeToCross:
            return 0.2
        case .navigationTurn:
            return 0.4
        case .none:
            return 0
        }
    }
}
