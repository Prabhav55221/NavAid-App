///
//  SettingsView.swift
//  NavAid
//
//  TTS-driven user profile survey with audio input
//

import SwiftUI
import AVFoundation
import Combine

@MainActor
class SettingsViewModel: ObservableObject {
    @Published var currentQuestionIndex = 0
    @Published var isRecording = false
    @Published var answers: [String: String] = [:]
    @Published var surveyComplete = false
    @Published var statusMessage = ""

    private let ttsService = TTSService()
    private let profileService = UserProfileService()
    private var audioRecorder: AVAudioRecorder?
    private var recordingURL: URL?

    private let baseURL = "http://localhost:8000"

    var currentQuestion: SurveyQuestion {
        SurveyQuestion.questions[currentQuestionIndex]
    }

    var isLastQuestion: Bool {
        currentQuestionIndex == SurveyQuestion.questions.count - 1
    }

    func startSurvey() {
        currentQuestionIndex = 0
        answers = [:]
        surveyComplete = false
        speakCurrentQuestion()
    }

    func speakCurrentQuestion() {
        let question = currentQuestion
        let prefix = "Question \(question.id) of \(SurveyQuestion.questions.count). "
        ttsService.speak(prefix + question.question)
        statusMessage = "Listening to question..."
    }

    func startRecording() {
        guard !isRecording else { return }

        // Request microphone permission (iOS 17+)
        AVAudioApplication.requestRecordPermission { [weak self] allowed in
            guard let self = self else { return }

            Task { @MainActor in
                if allowed {
                    self.setupRecorder()
                } else {
                    self.statusMessage = "Microphone permission denied"
                }
            }
        }
    }

    private func setupRecorder() {
        let audioSession = AVAudioSession.sharedInstance()

        do {
            try audioSession.setCategory(.record, mode: .default)
            try audioSession.setActive(true)

            // Create temporary file for recording
            let tempDir = FileManager.default.temporaryDirectory
            recordingURL = tempDir.appendingPathComponent("recording_\(UUID().uuidString).m4a")

            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44100.0,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]

            audioRecorder = try AVAudioRecorder(url: recordingURL!, settings: settings)
            audioRecorder?.record()

            isRecording = true
            statusMessage = "Recording... Tap to stop"
            print("🎤 Recording started")

        } catch {
            print("❌ Recording setup failed: \(error)")
            statusMessage = "Recording failed"
        }
    }

    func stopRecording() {
        guard isRecording else { return }

        audioRecorder?.stop()
        isRecording = false
        statusMessage = "Processing your answer..."

        print("🛑 Recording stopped")

        // Transcribe the audio
        if let url = recordingURL {
            transcribeAudio(url: url)
        }
    }

    private func transcribeAudio(url: URL) {
        Task {
            do {
                let transcription = try await sendAudioToBackend(url: url)
                print("📝 Transcription: \(transcription)")

                // Save answer
                answers[currentQuestion.key] = transcription
                statusMessage = "Answer saved: \(transcription)"

                // Clean up recording
                try? FileManager.default.removeItem(at: url)

                // Move to next question or finish
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    if self.isLastQuestion {
                        self.finishSurvey()
                    } else {
                        self.nextQuestion()
                    }
                }

            } catch {
                print("❌ Transcription error: \(error)")
                statusMessage = "Transcription failed. Please try again."
            }
        }
    }

    private func sendAudioToBackend(url: URL) async throws -> String {
        let uploadURL = URL(string: "\(baseURL)/api/transcribe")!

        var request = URLRequest(url: uploadURL)
        request.httpMethod = "POST"

        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        // Build multipart form data
        var body = Data()

        // Add audio file
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"audio\"; filename=\"recording.m4a\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: audio/m4a\r\n\r\n".data(using: .utf8)!)
        body.append(try Data(contentsOf: url))
        body.append("\r\n".data(using: .utf8)!)
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)

        request.httpBody = body

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw NSError(domain: "TranscriptionError", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response"])
        }

        let result = try JSONDecoder().decode([String: String].self, from: data)
        return result["text"] ?? ""
    }

    func nextQuestion() {
        if currentQuestionIndex < SurveyQuestion.questions.count - 1 {
            currentQuestionIndex += 1
            speakCurrentQuestion()
        }
    }

    func previousQuestion() {
        if currentQuestionIndex > 0 {
            currentQuestionIndex -= 1
            speakCurrentQuestion()
        }
    }

    func finishSurvey() {
        // Build profile from answers
        let profile = UserProfile(
            name: answers["name"] ?? "",
            age: answers["age"] ?? "",
            visionProblems: answers["visionProblems"] ?? "",
            assistiveDevices: answers["assistiveDevices"] ?? "",
            otherVisionDefects: answers["otherVisionDefects"] ?? "",
            primaryNavigationEnvironments: answers["primaryNavigationEnvironments"] ?? "",
            navigationChallenges: answers["navigationChallenges"] ?? "",
            emergencyContact: answers["emergencyContact"] ?? "",
            completedAt: Date(),
            version: "1.0"
        )

        do {
            try profileService.saveProfile(profile)

            // Generate personalized color scheme based on colorblindness
            Task {
                await generateColorScheme(colorblindDescription: profile.otherVisionDefects)
            }

            surveyComplete = true
            ttsService.speak("Thank you! Your profile has been saved. You can now use NavAid.")
            statusMessage = "Profile saved successfully!"
        } catch {
            print("❌ Failed to save profile: \(error)")
            statusMessage = "Failed to save profile"
        }
    }

    private func generateColorScheme(colorblindDescription: String) async {
        let colorService = ColorSchemeService()

        print("🎨 Generating personalized color scheme...")
        statusMessage = "Personalizing your color scheme..."

        do {
            let scheme = try await colorService.generateColorScheme(colorblindDescription: colorblindDescription)
            colorService.saveColorScheme(scheme)

            print("✅ Color scheme generated and saved!")
            print("   Start: \(scheme.startButton)")
            print("   Pause: \(scheme.pauseButton)")
            print("   End: \(scheme.endButton)")
            print("   Scene: \(scheme.sceneButton)")
            print("   Deep Analyze: \(scheme.deepAnalyzeButton)")

            statusMessage = "Profile and color scheme saved!"
        } catch {
            print("⚠️ Failed to generate color scheme, using defaults: \(error)")
            // Save default scheme as fallback
            colorService.saveColorScheme(NavAidColorScheme.default)
        }
    }
}

struct SettingsView: View {
    @StateObject private var viewModel = SettingsViewModel()
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack {
            // Background gradient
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
                    Text("User Profile Setup")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    if !viewModel.surveyComplete {
                        Text("Question \(viewModel.currentQuestionIndex + 1) of \(SurveyQuestion.questions.count)")
                            .font(.system(size: 20, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.7))
                    }
                }
                .padding(.top, 0)

                Spacer()

                if viewModel.surveyComplete {
                    // Survey complete
                    VStack(spacing: 20) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 80))
                            .foregroundColor(.green)

                        Text("Profile Complete!")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundColor(.white)

                        Text(viewModel.statusMessage)
                            .font(.system(size: 18, design: .rounded))
                            .foregroundColor(.white.opacity(0.8))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)

                        Button(action: { dismiss() }) {
                            Text("Done")
                                .font(.system(size: 22, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                                .frame(width: 200, height: 70)
                                .background(
                                    RoundedRectangle(cornerRadius: 24)
                                        .fill(Color.green)
                                        .shadow(color: .green.opacity(0.4), radius: 10)
                                )
                        }
                        .padding(.top, 20)
                    }

                } else {
                    // Survey in progress
                    VStack(spacing: 30) {
                        // Question text
                        Text(viewModel.currentQuestion.question)
                            .font(.system(size: 24, weight: .medium, design: .rounded))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 30)
                            .fixedSize(horizontal: false, vertical: true)

                        // Status message
                        Text(viewModel.statusMessage)
                            .font(.system(size: 18, design: .rounded))
                            .foregroundColor(AppColors.pastelBlue)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)

                        // Record button
                        Button(action: {
                            if viewModel.isRecording {
                                viewModel.stopRecording()
                            } else {
                                viewModel.startRecording()
                            }
                        }) {
                            VStack(spacing: 15) {
                                Image(systemName: viewModel.isRecording ? "stop.circle.fill" : "mic.circle.fill")
                                    .font(.system(size: 80))
                                    .foregroundColor(viewModel.isRecording ? .red : .white)

                                Text(viewModel.isRecording ? "Tap to Stop Recording" : "Tap to Answer")
                                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                                    .foregroundColor(.white)
                            }
                            .frame(width: 280, height: 200)
                            .background(
                                RoundedRectangle(cornerRadius: 30)
                                    .fill(viewModel.isRecording ? Color.red.opacity(0.2) : AppColors.pastelBlue.opacity(0.3))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 30)
                                            .stroke(viewModel.isRecording ? Color.red : AppColors.pastelBlue, lineWidth: 3)
                                    )
                            )
                        }
                        .disabled(viewModel.statusMessage.contains("Processing"))

                        // Navigation buttons
                        HStack(spacing: 20) {
                            // Previous button
                            if viewModel.currentQuestionIndex > 0 {
                                Button(action: { viewModel.previousQuestion() }) {
                                    HStack {
                                        Image(systemName: "chevron.left")
                                        Text("Previous")
                                    }
                                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                                    .foregroundColor(.white)
                                    .frame(width: 140, height: 50)
                                    .background(
                                        RoundedRectangle(cornerRadius: 20)
                                            .fill(AppColors.pastelOrange.opacity(0.5))
                                    )
                                }
                            }

                            // Repeat question button
                            Button(action: { viewModel.speakCurrentQuestion() }) {
                                VStack(spacing: 8) {
                                    Image(systemName: "speaker.wave.2.fill")
                                    Text("Repeat")
                                }
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                                .frame(width: 120, height: 50)
                                .background(
                                    RoundedRectangle(cornerRadius: 20)
                                        .fill(AppColors.pastelPurple.opacity(0.5))
                                )
                            }
                        }
                    }
                }

                Spacer()
            }
        }
        .onAppear {
            viewModel.startSurvey()
        }
    }
}
