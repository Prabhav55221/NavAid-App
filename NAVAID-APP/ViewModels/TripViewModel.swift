///
//  TripViewModel.swift
//  NavAid
//
//  Main view model managing trip state and interactions
//

import Foundation
import Combine
import AVFoundation

@MainActor
class TripViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var isInTrip = false
    @Published var tripState: TripState = .idle
    @Published var currentInstruction: String = ""
    @Published var showingHapticFeedback = false
    @Published var currentHapticPattern: HapticPattern = .none
    @Published var isProcessingDeepAnalyze = false  // Block other commands during deep analyze
    @Published var isPlayingIntroAudio = false  // Track if intro audio is playing
    @Published var hasPlayedIntro = false  // Track if intro has been played this session
    @Published var isPaused = false  // Track if trip is paused

    // MARK: - Services
    private let geminiService = GeminiAPIService()
    private let ttsService = TTSService()
    private let hapticService = HapticService()
    private let photoLoader = PhotoLoader()

    // MARK: - Trip Data
    private var simulatedDirections: SimulatedDirections?
    private var currentStepIndex = 0
    private var currentPhotoIndex = 0
    private var cachedInstruction = CachedInstruction()

    // MARK: - Timers
    private var navigationTimer: Timer?

    // MARK: - Audio Player
    private var audioPlayer: AVAudioPlayer?

    // MARK: - Initialization
    init() {
        loadSimulatedDirections()
    }

    // MARK: - Public Methods

    func loadGoogleMapsTrip(_ trip: TripGenerationResponse) {
        print("🗺️ Loading Google Maps trip: \(trip.origin) → \(trip.destination)")

        // Convert Google Maps response to SimulatedDirections format
        let metadata = TripMetadata(
            origin: trip.origin,
            destination: trip.destination,
            totalDistanceMeters: trip.distanceMeters,
            estimatedDurationMinutes: trip.durationSeconds / 60,
            numSteps: trip.numSteps
        )

        let instructions = trip.steps.enumerated().map { index, step in
            DirectionInstruction(
                stepNumber: index + 1,
                instruction: step.instruction,
                distanceMeters: step.distanceMeters,
                durationSeconds: step.durationSeconds,
                maneuver: step.maneuver ?? "straight",
                ttsText: step.instruction
            )
        }

        let directions = SimulatedDirections(
            tripMetadata: metadata,
            instructions: instructions
        )

        self.simulatedDirections = directions
        self.currentStepIndex = 0
        self.currentPhotoIndex = 0

        // Start trip immediately
        startTrip()
    }

    func startTrip() {
        print("🚀 Starting trip...")

        // Play haptic feedback for trip start
        playHaptic(.navigationTurn)

        // Transition to in-trip view first
        self.isInTrip = true
        self.tripState = .active
        self.currentStepIndex = 0
        self.currentPhotoIndex = 0

        // Wait a moment, then speak the trip start message (skippable)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.speakIntro(AppStrings.tripStartMessage) { [weak self] in
                // After trip start message finishes, start the demo loops
                print("✅ Trip start message complete. Starting navigation loops...")

                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    self?.startNavigationLoop()
                }
            }
        }
    }

    func stopTrip() {
        print("🛑 Stopping trip...")
        stopAllTimers()

        speak(AppStrings.tripEndMessage)

        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            self.isInTrip = false
            self.tripState = .idle
            self.currentStepIndex = 0
            self.currentPhotoIndex = 0
            self.isPaused = false
        }
    }

    func pauseTrip() {
        print("⏸️ Pausing trip...")
        isPaused = true
        stopAllTimers()
        ttsService.stopSpeaking()
        speak("Trip paused")
    }

    func resumeTrip() {
        print("▶️ Resuming trip...")
        isPaused = false
        speak("Resuming trip")

        // Resume navigation after brief delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            self.startNavigationLoop()
        }
    }

    func repeatLastInstruction() {
        guard !isProcessingDeepAnalyze else {
            print("⚠️ Cannot repeat - deep analyze in progress")
            return
        }

        print("🔁 Repeating last instruction...")
        let instruction = cachedInstruction.getCombinedInstruction()
        speak(instruction)
    }

    func performSceneUnderstanding() {
        guard !isProcessingDeepAnalyze else {
            print("⚠️ Cannot perform scene understanding - deep analyze in progress")
            return
        }

        print("🏙️ Performing scene understanding...")
        speak("Analyzing scene. Please wait.")

        Task { @MainActor in
            do {
                // Load a random scene photo
                guard let photoPath = self.photoLoader.getScenePhoto() else {
                    self.speak("No scene photo available for demo.")
                    return
                }

                let response = try await self.geminiService.analyzeScene(imagePath: photoPath)

                // Speak the one-sentence summary
                self.speak(response.oneSentenceSummary)

            } catch {
                print("❌ Scene understanding error: \(error)")
                self.speak("Scene analysis failed. Please try again.")
            }
        }
    }

    func performDeepAnalyze() {
        guard !isProcessingDeepAnalyze else {
            print("⚠️ Deep analyze already in progress")
            return
        }

        print("🚦 Performing deep analyze (traffic light)...")
        isProcessingDeepAnalyze = true

        // Pause navigation timer during deep analyze
        stopAllTimers()

        speak("Analyzing traffic light. Please wait.")
        playHaptic(.trafficLight)

        Task { @MainActor in
            do {
                // Load a traffic light photo
                guard let photoPath = self.photoLoader.getTrafficLightPhoto() else {
                    self.speak("No traffic light photo available for demo.")
                    self.isProcessingDeepAnalyze = false
                    // Resume navigation if in trip
                    if self.isInTrip {
                        self.startNavigationLoop()
                    }
                    return
                }

                let response = try await self.geminiService.analyzeTrafficLight(imagePath: photoPath)

                // Speak the instruction
                self.speak(response.instruction)

                // Play appropriate haptic
                let hapticPattern: HapticPattern = response.safeToCross ? .safeToCross : .doNotCross
                self.playHaptic(hapticPattern)

                // Wait 10 seconds after deep analyze completes
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    self.isProcessingDeepAnalyze = false

                    // Resume navigation if in trip
                    if self.isInTrip {
                        print("✅ Deep analyze complete. Resuming navigation...")
                        self.startNavigationLoop()
                    }
                }

            } catch {
                print("❌ Deep analyze error: \(error)")
                self.speak("Traffic light analysis failed. Please try again.")
                self.isProcessingDeepAnalyze = false

                // Resume navigation if in trip
                if self.isInTrip {
                    self.startNavigationLoop()
                }
            }
        }
    }

    // MARK: - Private Methods

    private func loadSimulatedDirections() {
        // Load the simulated_directions.json file
        let pocDemoPath = "/Users/prabhavsingh/Documents/CLASSES/Fall2025/NAVAID/POC_DEMO/demo_data/simulated_directions.json"

        guard let data = try? Data(contentsOf: URL(fileURLWithPath: pocDemoPath)) else {
            print("❌ Failed to load simulated directions")
            return
        }

        do {
            simulatedDirections = try JSONDecoder().decode(SimulatedDirections.self, from: data)
            print("✅ Loaded \(simulatedDirections?.instructions.count ?? 0) directions")
        } catch {
            print("❌ Failed to decode directions: \(error)")
        }
    }

    private func startNavigationLoop() {
        // Play first instruction immediately
        playNextNavigationInstruction()

        // Timer for subsequent instructions (longer interval since each includes 10s delay)
        navigationTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.playNextNavigationInstruction()
        }
    }

    private func playNextNavigationInstruction() {
        guard let directions = simulatedDirections,
              currentStepIndex < directions.instructions.count else {
            // Trip complete
            stopTrip()
            return
        }

        let instruction = directions.instructions[currentStepIndex]
        print("📍 Step \(currentStepIndex + 1): \(instruction.ttsText)")

        // Get corresponding photo
        guard let photoPath = photoLoader.getTripPhoto(index: currentStepIndex) else {
            print("⚠️ No photo for step \(currentStepIndex + 1) - using instruction only")
            // No photo - just speak navigation instruction
            speak(instruction.ttsText) { [weak self] in
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    print("✅ 10-second delay complete")
                }
            }
            cachedInstruction.cache(mapsInstruction: instruction.ttsText, geminiInstruction: nil)
            currentStepIndex += 1
            return
        }

        // Call combined navigation guidance API
        Task { @MainActor in
            do {
                print("🤖 Calling navigation guidance API...")
                let response = try await geminiService.getNavigationGuidance(
                    navigationInstruction: instruction.ttsText,
                    imagePath: photoPath
                )

                print("✅ Got response - hazard: \(response.hazardDetected), traffic: \(response.trafficLightDetected)")

                // Desired sequence for every step:
                // 1) Hazard guidance (if any), 2) Traffic light info (if any), 3) Navigation instruction (always)
                var sequence: [(text: String, haptic: HapticPattern?)] = []

                // 1) Hazard
                if response.hazardDetected && !response.hazardGuidance.isEmpty {
                    let hazardHaptic = getHapticPattern(from: response.hapticRecommendation)
                    sequence.append((text: response.hazardGuidance, haptic: hazardHaptic))
                    print("⚠️ HAZARD: \(response.hazardGuidance)")
                }

                // 2) Traffic light
                var trafficMsg: String? = nil
                if response.trafficLightDetected, let trafficInfo = response.trafficLightInfo {
                    trafficMsg = "Traffic light crossing in \(trafficInfo.approximateDistanceMeters) meters. Use Deep Analyze when you reach it."
                    sequence.append((text: trafficMsg!, haptic: .trafficLight))
                }

                // 3) Navigation (always)
                sequence.append((text: response.navigationInstruction, haptic: nil))

                @MainActor
                func speakSequence(_ idx: Int) {
                    if idx >= sequence.count {
                        // After finishing navigation, wait 10 seconds
                        print("⏱️ Waiting 10 seconds for demo talk time...")
                        DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                            print("✅ 10-second delay complete")
                        }
                        return
                    }

                    let item = sequence[idx]
                    speak(item.text) { [weak self] in
                        guard let self = self else { return }
                        if let h = item.haptic { self.playHaptic(h) }
                        // Add a small pause only after hazard guidance before continuing
                        let isFirstHazard = (idx == 0) && (response.hazardDetected && !response.hazardGuidance.isEmpty)
                        let delay: Double = isFirstHazard ? 0.8 : 0.0
                        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                            speakSequence(idx + 1)
                        }
                    }
                }

                // Start speaking in order
                speakSequence(0)

                // Cache combined instruction (navigation + any guidance)
                var combinedGemini: String? = nil
                if response.hazardDetected && !response.hazardGuidance.isEmpty {
                    combinedGemini = response.hazardGuidance
                }
                if let tMsg = trafficMsg {
                    combinedGemini = [combinedGemini, tMsg].compactMap { $0 }.joined(separator: " ")
                }
                cachedInstruction.cache(
                    mapsInstruction: response.navigationInstruction,
                    geminiInstruction: combinedGemini
                )

                currentStepIndex += 1

            } catch {
                print("❌ Navigation guidance error: \(error)")
                // Fallback - just speak original instruction
                speak(instruction.ttsText) { [weak self] in
                    DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                        print("✅ 10-second delay complete")
                    }
                }
                cachedInstruction.cache(mapsInstruction: instruction.ttsText, geminiInstruction: nil)
                currentStepIndex += 1
            }
        }
    }


    private func getHapticPattern(from recommendation: String) -> HapticPattern {
        switch recommendation.lowercased() {
        case "left_haptic":
            return .leftObstacle
        case "right_haptic":
            return .rightObstacle
        case "full_haptic":
            return .frontObstacle
        default:
            return .none
        }
    }

    private func stopAllTimers() {
        navigationTimer?.invalidate()
        navigationTimer = nil
    }

    // MARK: - Audio & Haptic

    func speak(_ text: String, completion: (() -> Void)? = nil) {
        print("🔊 TTS: \(text)")
        ttsService.speak(text, completion: completion)
    }

    func stopSpeaking() {
        print("⏹️ Stopping TTS")
        ttsService.stopSpeaking()
        isPlayingIntroAudio = false

        // If we're in a trip and skip the intro, start navigation immediately
        if isInTrip && tripState == .active {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.startNavigationLoop()
            }
        }
    }

    func speakIntro(_ text: String, completion: (() -> Void)? = nil) {
        print("🔊 Intro TTS: \(text)")
        isPlayingIntroAudio = true
        hasPlayedIntro = true  // Mark intro as played
        ttsService.speak(text) { [weak self] in
            self?.isPlayingIntroAudio = false
            completion?()
        }
    }

    private func playHaptic(_ pattern: HapticPattern) {
        guard pattern != .none else { return }

        print("📳 Haptic: \(pattern)")

        // Show visual feedback
        currentHapticPattern = pattern
        showingHapticFeedback = true

        // Hide after animation completes
        let duration = getHapticDuration(pattern)
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            self.showingHapticFeedback = false
        }

        // Play actual haptic
        hapticService.playHaptic(pattern)
    }

    private func getHapticDuration(_ pattern: HapticPattern) -> Double {
        switch pattern {
        case .leftObstacle, .rightObstacle:
            return 0.6 // 2 pulses × 0.3s
        case .frontObstacle, .trafficLight, .doNotCross:
            return 1.5 // 3 pulses × 0.5s
        case .safeToCross:
            return 0.4 // 2 pulses × 0.2s
        case .navigationTurn:
            return 0.4 // 1 pulse
        case .none:
            return 0
        }
    }
}
