///
//  TripSetupView.swift
//  NavAid
//
//  Voice-based trip setup with Google Maps integration
//

import SwiftUI
import AVFoundation
import Combine

struct TripSetupView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel = TripSetupViewModel()

    var onTripReady: (TripGenerationResponse) -> Void

    var body: some View {
        ZStack {
            // Background gradient - MATCH SETTINGS VIEW
            LinearGradient(
                colors: [Color(hex: "1C1C1E"), Color(hex: "2C2C2E")],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 30) {
                // Close button - Top Right
                HStack {
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(.white.opacity(0.8))
                            .padding()
                    }
                }
                .padding(.top, 20)
                .padding(.trailing, 10)

                // Header
                VStack(spacing: 10) {
                    Text("Trip Setup")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    Text(viewModel.currentStep == .origin ? "Where are you starting from?" : "Where do you want to go?")
                        .font(.system(size: 20, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 0)

                Spacer()

                // Voice Input Display
                VStack(spacing: 20) {
                    // Current Input
                    Text(viewModel.currentInput.isEmpty ? "Tap to speak..." : viewModel.currentInput)
                        .font(.system(size: 24, weight: .medium, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 30)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)

                    // Show status message
                    if !viewModel.statusMessage.isEmpty {
                        Text(viewModel.statusMessage)
                            .font(.system(size: 18, design: .rounded))
                            .foregroundColor(AppColors.pastelBlue)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }

                    // Show both when both are filled
                    if !viewModel.originText.isEmpty && !viewModel.destinationText.isEmpty {
                        VStack(spacing: 8) {
                            HStack {
                                Text("From:")
                                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                                    .foregroundColor(AppColors.pastelBlue)
                                Text(viewModel.originText)
                                    .font(.system(size: 16, design: .rounded))
                                    .foregroundColor(.white)
                            }
                            HStack {
                                Text("To:")
                                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                                    .foregroundColor(AppColors.pastelBlue)
                                Text(viewModel.destinationText)
                                    .font(.system(size: 16, design: .rounded))
                                    .foregroundColor(.white)
                            }
                        }
                        .padding()
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(12)
                    }
                }

                Spacer()

                Spacer()

                // Record button - MATCH SETTINGS STYLE
                Button(action: {
                    if viewModel.currentStep == .ready {
                        Task {
                            await viewModel.generateTrip()
                        }
                    } else {
                        if viewModel.isListening {
                            viewModel.stopListening()
                        } else {
                            viewModel.startListening()
                        }
                    }
                }) {
                    VStack(spacing: 15) {
                        Image(systemName: viewModel.currentStep == .ready ? "arrow.forward.circle.fill" : (viewModel.isListening ? "stop.circle.fill" : "mic.circle.fill"))
                            .font(.system(size: 80))
                            .foregroundColor(viewModel.isListening ? .red : .white)

                        Text(viewModel.currentStep == .ready ? "Generate Trip" : (viewModel.isListening ? "Tap to Stop Recording" : "Tap to Speak"))
                            .font(.system(size: 20, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                    }
                    .frame(width: 280, height: 200)
                    .background(
                        RoundedRectangle(cornerRadius: 30)
                            .fill(viewModel.isListening ? Color.red.opacity(0.2) : AppColors.pastelBlue.opacity(0.3))
                            .overlay(
                                RoundedRectangle(cornerRadius: 30)
                                    .stroke(viewModel.isListening ? Color.red : AppColors.pastelBlue, lineWidth: 3)
                            )
                    )
                }
                .disabled(viewModel.isGenerating || viewModel.currentInput.contains("Processing"))

                // Last Trip Button (only show if exists) - MATCH SETTINGS STYLE
                if let lastTrip = viewModel.lastTrip {
                    Button(action: {
                        Task {
                            await viewModel.useLastTrip()
                        }
                    }) {
                        HStack {
                            Image(systemName: "arrow.clockwise")
                            Text("Use Last Trip")
                        }
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                        .frame(width: 200, height: 50)
                        .background(
                            RoundedRectangle(cornerRadius: 20)
                                .fill(AppColors.pastelPurple.opacity(0.5))
                        )
                    }
                    .disabled(viewModel.isGenerating)
                }

                Spacer()
            }

            // Loading Overlay - MATCH SETTINGS STYLE
            if viewModel.isGenerating {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()

                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.5)
                        .tint(.white)
                    Text("Generating trip...")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                }
                .padding(40)
                .background(AppColors.pastelBlue.opacity(0.9))
                .cornerRadius(20)
            }
        }
        .alert("Trip Ready", isPresented: $viewModel.showingTripReady) {
            Button("Start Navigation") {
                if let trip = viewModel.generatedTrip {
                    onTripReady(trip)
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            if let trip = viewModel.generatedTrip {
                Text("\(trip.numSteps) steps • \(trip.distanceMeters/1000).\(trip.distanceMeters%1000/100) km")
            }
        }
        .alert("Error", isPresented: $viewModel.showingError) {
            Button("OK") {}
        } message: {
            Text(viewModel.errorMessage)
        }
        .task {
            await viewModel.loadLastTrip()
        }
    }
}

// MARK: - ViewModel

@MainActor
class TripSetupViewModel: NSObject, ObservableObject, AVAudioRecorderDelegate {
    @Published var currentStep: SetupStep = .origin
    @Published var originText = ""
    @Published var destinationText = ""
    @Published var currentInput = ""
    @Published var statusMessage = ""
    @Published var isListening = false
    @Published var isGenerating = false
    @Published var showingTripReady = false
    @Published var showingError = false
    @Published var errorMessage = ""
    @Published var generatedTrip: TripGenerationResponse?
    @Published var lastTrip: TripHistoryItem?

    private let mapsService = GoogleMapsService()
    private let ttsService = TTSService()
    private var audioRecorder: AVAudioRecorder?
    private var recordingURL: URL?

    enum SetupStep {
        case origin, destination, ready
    }

    func loadLastTrip() async {
        do {
            let history = try await mapsService.getTripHistory()
            lastTrip = history.first
            if lastTrip != nil {
                print("✅ Loaded last trip")
            }
        } catch {
            print("ℹ️ No trip history available (first-time user)")
            lastTrip = nil
        }
    }

    func startListening() {
        guard !isListening else {
            stopListening()
            return
        }

        isListening = true
        currentInput = "Listening..."

        // Setup audio recording
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.record, mode: .default)
            try session.setActive(true)

            // Create temporary file
            let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            recordingURL = documentsPath.appendingPathComponent("voice_input.m4a")

            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 16000,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]

            audioRecorder = try AVAudioRecorder(url: recordingURL!, settings: settings)
            audioRecorder?.delegate = self
            audioRecorder?.record()

            // Auto-stop after 10 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
                if self?.isListening == true {
                    self?.stopListening()
                }
            }

        } catch {
            print("Recording error: \(error)")
            isListening = false
            currentInput = ""
        }
    }

    func stopListening() {
        guard isListening else { return }

        audioRecorder?.stop()
        isListening = false

        // Transcribe
        Task {
            await transcribeAndProcess()
        }
    }

    private func transcribeAndProcess() async {
        guard let recordingURL = recordingURL else { return }

        currentInput = "Processing..."
        statusMessage = "Transcribing your speech..."

        do {
            // Send to backend for transcription
            let url = URL(string: "http://localhost:8000/api/transcribe")!
            var request = URLRequest(url: url)
            request.httpMethod = "POST"

            let boundary = UUID().uuidString
            request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

            var body = Data()
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"audio\"; filename=\"audio.m4a\"\r\n".data(using: .utf8)!)
            body.append("Content-Type: audio/m4a\r\n\r\n".data(using: .utf8)!)
            body.append(try Data(contentsOf: recordingURL))
            body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

            request.httpBody = body

            let (data, _) = try await URLSession.shared.data(for: request)
            let response = try JSONDecoder().decode(TranscriptionResponse.self, from: data)

            let transcribedText = response.text

            // Update current step
            if currentStep == .origin {
                originText = transcribedText
                currentInput = transcribedText
                statusMessage = ""
                ttsService.speak("Starting from \(transcribedText). Now, where do you want to go?")
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
                    self?.currentStep = .destination
                    self?.currentInput = ""
                }
            } else if currentStep == .destination {
                destinationText = transcribedText
                currentInput = transcribedText
                statusMessage = ""
                currentStep = .ready
                ttsService.speak("Got it. Going to \(transcribedText). Ready to generate your trip.")
            }

        } catch {
            print("Transcription error: \(error)")
            currentInput = ""
            statusMessage = "Error: Could not understand speech"
            errorMessage = "Could not understand speech. Please try again."
            showingError = true
        }
    }

    func generateTrip() async {
        guard !originText.isEmpty && !destinationText.isEmpty else { return }

        isGenerating = true

        do {
            let trip = try await mapsService.generateTrip(origin: originText, destination: destinationText)
            generatedTrip = trip
            showingTripReady = true
        } catch {
            errorMessage = "Failed to generate trip. Please check your internet connection."
            showingError = true
        }

        isGenerating = false
    }

    func useLastTrip() async {
        guard let last = lastTrip else { return }

        isGenerating = true
        originText = last.origin
        destinationText = last.destination
        currentStep = .ready

        do {
            // Just regenerate using cached origin/destination - backend will use cache
            let trip = try await mapsService.generateTrip(origin: last.origin, destination: last.destination)
            generatedTrip = trip
            showingTripReady = true
            print("✅ Loaded last trip: \(last.origin) → \(last.destination)")
        } catch {
            print("❌ Failed to load last trip: \(error)")
            errorMessage = "Failed to load last trip: \(error.localizedDescription)"
            showingError = true
        }

        isGenerating = false
    }
}

struct TranscriptionResponse: Codable {
    let text: String
}
