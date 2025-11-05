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

    func useDefaultAnswer() {
        let questionKey = currentQuestion.key

        guard let defaultAnswer = SurveyQuestion.defaultAnswers[questionKey] else {
            statusMessage = "No default answer available"
            return
        }

        // Save the default answer
        answers[questionKey] = defaultAnswer
        statusMessage = "Used default answer"
        print("✅ Used default answer for \(questionKey): \(defaultAnswer)")

        // Move to next question or finish
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            if self.isLastQuestion {
                self.finishSurvey()
            } else {
                self.nextQuestion()
            }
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

            // Notify app to reload colors
            NotificationCenter.default.post(name: NSNotification.Name("ColorSchemeUpdated"), object: nil)
        } catch {
            print("⚠️ Failed to generate color scheme, using defaults: \(error)")
            // Save default scheme as fallback
            colorService.saveColorScheme(NavAidColorScheme.default)
            NotificationCenter.default.post(name: NSNotification.Name("ColorSchemeUpdated"), object: nil)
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
                // Close button - Top Right (fixed position)
                HStack {
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(.white.opacity(0.8))
                            .padding(16)
                    }
                }
                .frame(height: 60)
                .padding(.trailing, 5)

                // Header
                VStack(spacing: 10) {
                    Text("User Profile Setup")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    if !viewModel.surveyComplete {
                        Text("Question \(viewModel.currentQuestionIndex + 1) of \(SurveyQuestion.questions.count)")
                            .font(.system(size: 20, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.7))

                        // Progress Bar
                        GeometryReader { geometry in
                            ZStack(alignment: .leading) {
                                // Background track
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color.white.opacity(0.2))
                                    .frame(height: 8)

                                // Progress fill
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(
                                        LinearGradient(
                                            colors: [AppColors.pastelBlue, AppColors.pastelPurple],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(
                                        width: geometry.size.width * CGFloat(viewModel.currentQuestionIndex + 1) / CGFloat(SurveyQuestion.questions.count),
                                        height: 8
                                    )
                                    .animation(.easeInOut(duration: 0.3), value: viewModel.currentQuestionIndex)
                            }
                        }
                        .frame(height: 8)
                        .padding(.horizontal, 40)
                        .padding(.top, 10)
                    }
                }
                .padding(.top, 0)

                Spacer()

                if viewModel.surveyComplete {
                    // Celebration Screen
                    CelebrationView(statusMessage: viewModel.statusMessage, onDismiss: { dismiss() })

                } else {
                    // Survey in progress
                    VStack(spacing: 25) {
                        // Question text (smaller for long questions)
                        Text(viewModel.currentQuestion.question)
                            .font(.system(size: 20, weight: .medium, design: .rounded))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 30)
                            .fixedSize(horizontal: false, vertical: true)
                            .lineLimit(nil)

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
                            VStack(spacing: 12) {
                                Image(systemName: viewModel.isRecording ? "stop.circle.fill" : "mic.circle.fill")
                                    .font(.system(size: 70))
                                    .foregroundColor(viewModel.isRecording ? .red : .white)

                                Text(viewModel.isRecording ? "Stop" : "Answer")
                                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                                    .foregroundColor(.white)
                            }
                            .frame(width: 260, height: 180)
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

                        // Use Default Answer Button
                        Button(action: { viewModel.useDefaultAnswer() }) {
                            HStack(spacing: 10) {
                                Image(systemName: "text.badge.checkmark")
                                    .font(.system(size: 18))
                                Text("Use Default Answer")
                                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                            }
                            .foregroundColor(.white)
                            .frame(width: 280, height: 55)
                            .background(
                                RoundedRectangle(cornerRadius: 20)
                                    .fill(AppColors.pastelGreen.opacity(0.6))
                                    .shadow(color: AppColors.pastelGreen.opacity(0.3), radius: 8)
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
                                Text("Repeat")
                                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                                    .foregroundColor(.white)
                                    .frame(width: 110, height: 50)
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

// MARK: - Celebration View Component

struct CelebrationView: View {
    let statusMessage: String
    let onDismiss: () -> Void

    @State private var checkmarkScale: CGFloat = 0.0
    @State private var checkmarkRotation: Double = -180
    @State private var textOpacity: Double = 0.0
    @State private var buttonOpacity: Double = 0.0
    @State private var particlesOpacity: Double = 0.0

    var body: some View {
        VStack(spacing: 30) {
            // Animated particle effects
            ZStack {
                ForEach(0..<12, id: \.self) { index in
                    Image(systemName: "star.fill")
                        .font(.system(size: CGFloat.random(in: 12...24)))
                        .foregroundColor([AppColors.pastelBlue, AppColors.pastelPurple, AppColors.pastelGreen, Color.yellow].randomElement() ?? .yellow)
                        .offset(
                            x: cos(Double(index) * .pi / 6) * 80,
                            y: sin(Double(index) * .pi / 6) * 80
                        )
                        .opacity(particlesOpacity)
                }
            }

            // Animated Checkmark
            ZStack {
                // Glowing circle background
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.green.opacity(0.6), Color.green.opacity(0.2)],
                            center: .center,
                            startRadius: 20,
                            endRadius: 80
                        )
                    )
                    .frame(width: 140, height: 140)

                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 100))
                    .foregroundColor(.green)
                    .scaleEffect(checkmarkScale)
                    .rotationEffect(.degrees(checkmarkRotation))
            }

            // Success message
            VStack(spacing: 12) {
                Text("🎉 Congratulations! 🎉")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .opacity(textOpacity)

                Text("Profile Complete!")
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                    .foregroundColor(AppColors.pastelGreen)
                    .opacity(textOpacity)

                Text(statusMessage)
                    .font(.system(size: 18, design: .rounded))
                    .foregroundColor(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                    .opacity(textOpacity)

                Text("You're all set to start navigating!")
                    .font(.system(size: 16, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
                    .padding(.top, 8)
                    .opacity(textOpacity)
            }

            // Done button
            Button(action: onDismiss) {
                HStack(spacing: 12) {
                    Text("Start Exploring")
                    Image(systemName: "arrow.right.circle.fill")
                }
                .font(.system(size: 22, weight: .semibold, design: .rounded))
                .foregroundColor(.white)
                .frame(width: 260, height: 70)
                .background(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(
                            LinearGradient(
                                colors: [AppColors.pastelBlue, AppColors.pastelPurple],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .shadow(color: AppColors.pastelBlue.opacity(0.5), radius: 15, x: 0, y: 8)
                )
            }
            .padding(.top, 20)
            .opacity(buttonOpacity)
        }
        .onAppear {
            startCelebrationAnimation()
        }
    }

    private func startCelebrationAnimation() {
        // Checkmark pop-in with rotation
        withAnimation(.spring(response: 0.6, dampingFraction: 0.6, blendDuration: 0)) {
            checkmarkScale = 1.2
            checkmarkRotation = 0
        }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7, blendDuration: 0).delay(0.3)) {
            checkmarkScale = 1.0
        }

        // Particles fade in
        withAnimation(.easeIn(duration: 0.5).delay(0.2)) {
            particlesOpacity = 1.0
        }

        // Text fade in
        withAnimation(.easeIn(duration: 0.8).delay(0.5)) {
            textOpacity = 1.0
        }

        // Button fade in
        withAnimation(.easeIn(duration: 0.6).delay(0.9)) {
            buttonOpacity = 1.0
        }
    }
}
