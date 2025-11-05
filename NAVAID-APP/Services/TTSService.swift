///
//  TTSService.swift
//  NavAid
//
//  Text-to-Speech service using Coqui VITS (via Python backend)
//

import Foundation
import AVFoundation

class TTSService: NSObject, AVAudioPlayerDelegate, AVSpeechSynthesizerDelegate {
    private let baseURL = "http://localhost:8000"
    private var audioPlayer: AVAudioPlayer?

    // Fallback: iOS native TTS
    private let synthesizer = AVSpeechSynthesizer()

    // Completion handler for when audio finishes
    private var completionHandler: (() -> Void)?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String, completion: (() -> Void)? = nil) {
        self.completionHandler = completion

        // Try Coqui VITS first (via Python backend)
        Task {
            do {
                try await speakWithCoqui(text)
            } catch {
                // Fallback to native iOS TTS
                print("⚠️ Coqui TTS unavailable, using iOS native TTS")
                await speakWithNative(text)
            }
        }
    }

    // MARK: - Coqui VITS (Python Backend)

    private func speakWithCoqui(_ text: String) async throws {
        let url = URL(string: "\(baseURL)/api/tts")!

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = ["text": text]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw TTSError.serverError
        }

        // Response is audio WAV data
        try await playAudio(data: data)
    }

    private func playAudio(data: Data) async throws {
        // Save to temporary file
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("tts_\(UUID().uuidString).wav")

        try data.write(to: tempURL)

        // Play audio
        await MainActor.run {
            do {
                audioPlayer = try AVAudioPlayer(contentsOf: tempURL)
                audioPlayer?.delegate = self  // Set delegate to receive finish callback
                audioPlayer?.play()
            } catch {
                print("❌ Failed to play audio: \(error)")
                // Call completion handler even on error
                self.completionHandler?()
                self.completionHandler = nil
            }
        }
    }

    // MARK: - AVAudioPlayerDelegate

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        print("✅ Audio finished playing")
        // Call completion handler when audio finishes
        completionHandler?()
        completionHandler = nil
    }

    // MARK: - iOS Native TTS (Fallback)

    @MainActor
    private func speakWithNative(_ text: String) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = 0.5 // Slightly slower for accessibility
        utterance.pitchMultiplier = 1.0
        utterance.volume = 1.0

        synthesizer.speak(utterance)
    }

    func stopSpeaking() {
        audioPlayer?.stop()
        synthesizer.stopSpeaking(at: .immediate)
        completionHandler = nil  // Clear completion handler when stopped
    }

    // MARK: - AVSpeechSynthesizerDelegate

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        print("✅ Native TTS finished speaking")
        // Call completion handler when native TTS finishes
        completionHandler?()
        completionHandler = nil
    }
}

enum TTSError: Error {
    case serverError
    case audioError
}
