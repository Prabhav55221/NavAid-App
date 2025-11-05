//
//  InTripView.swift
//  NavAid
//
//  In-trip screen - Clean, modern 4-button layout
//

import SwiftUI

struct InTripView: View {
    @EnvironmentObject var tripViewModel: TripViewModel
    @State private var colorScheme: NavAidColorScheme? = nil
    @State private var showingSOSAlert = false

    var body: some View {
        ZStack {
            // Black background
            Color.black.edgesIgnoringSafeArea(.all)

            VStack(spacing: 0) {
                Spacer()
                    .frame(height: 60)

                // Top 2 Buttons Row
                HStack(spacing: 16) {
                    // Repeat Button - Personalized Pause Color
                    Button(action: {
                        tripViewModel.repeatLastInstruction()
                    }) {
                        VStack(spacing: 12) {
                            Image(systemName: "arrow.clockwise.circle.fill")
                                .font(.system(size: 36))
                            Text(AppStrings.repeatInstruction)
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .multilineTextAlignment(.center)
                        }
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 160)
                        .background(
                            RoundedRectangle(cornerRadius: 24)
                                .fill(tripViewModel.isProcessingDeepAnalyze ? (colorScheme?.pauseColor ?? AppColors.pastelOrange).opacity(0.5) : (colorScheme?.pauseColor ?? AppColors.pastelOrange))
                        )
                        .shadow(color: (colorScheme?.pauseColor ?? AppColors.pastelOrange).opacity(0.5), radius: 12, x: 0, y: 6)
                    }
                    .disabled(tripViewModel.isProcessingDeepAnalyze)

                    // Stop Trip Button - Personalized End Color
                    Button(action: {
                        tripViewModel.stopTrip()
                    }) {
                        VStack(spacing: 12) {
                            Image(systemName: "stop.circle.fill")
                                .font(.system(size: 36))
                            Text(AppStrings.stopTrip)
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .multilineTextAlignment(.center)
                        }
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 160)
                        .background(
                            RoundedRectangle(cornerRadius: 24)
                                .fill(colorScheme?.endColor ?? AppColors.pastelRed)
                        )
                        .shadow(color: (colorScheme?.endColor ?? AppColors.pastelRed).opacity(0.5), radius: 12, x: 0, y: 6)
                    }
                }
                .padding(.horizontal, 24)

                Spacer()
                    .frame(height: 40)

                // Logo Section - Center
                VStack(spacing: 12) {
                    // Use same LogoView component (smaller)
                    InTripLogoView()

                    Text(AppStrings.appName)
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .tracking(1.0)
                }

                Spacer()
                    .frame(height: 40)

                // Bottom 2 Buttons Row
                HStack(spacing: 16) {
                    // Deep Analyze Button - Personalized Color (same as scene)
                    Button(action: {
                        tripViewModel.performDeepAnalyze()
                    }) {
                        VStack(spacing: 12) {
                            Image(systemName: "magnifyingglass.circle.fill")
                                .font(.system(size: 36))
                            Text(AppStrings.deepAnalyze)
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .multilineTextAlignment(.center)
                        }
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 160)
                        .background(
                            RoundedRectangle(cornerRadius: 24)
                                .fill(colorScheme?.deepAnalyzeColor ?? AppColors.pastelPurple)
                        )
                        .shadow(color: (colorScheme?.deepAnalyzeColor ?? AppColors.pastelPurple).opacity(0.5), radius: 12, x: 0, y: 6)
                    }

                    // Scene Understanding Button - Personalized Color
                    Button(action: {
                        tripViewModel.performSceneUnderstanding()
                    }) {
                        VStack(spacing: 12) {
                            Image(systemName: "eye.circle.fill")
                                .font(.system(size: 36))
                            Text(AppStrings.sceneUnderstandingTrip)
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                        }
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 160)
                        .background(
                            RoundedRectangle(cornerRadius: 24)
                                .fill(tripViewModel.isProcessingDeepAnalyze ? (colorScheme?.sceneColor ?? AppColors.pastelGreen).opacity(0.5) : (colorScheme?.sceneColor ?? AppColors.pastelGreen))
                        )
                        .shadow(color: (colorScheme?.sceneColor ?? AppColors.pastelGreen).opacity(0.5), radius: 12, x: 0, y: 6)
                    }
                    .disabled(tripViewModel.isProcessingDeepAnalyze)
                }
                .padding(.horizontal, 24)

                Spacer()
                    .frame(height: 60)
            }

            // Haptic feedback visual indicator overlay
            if tripViewModel.showingHapticFeedback {
                HapticFeedbackView(pattern: tripViewModel.currentHapticPattern)
            }

            // Skip button - bottom center
            if tripViewModel.isPlayingIntroAudio {
                VStack {
                    Spacer()
                    Button(action: {
                        tripViewModel.stopSpeaking()
                    }) {
                        HStack(spacing: 8) {
                            Text("Skip")
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                            Image(systemName: "forward.fill")
                                .font(.system(size: 16))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 14)
                        .background(
                            Capsule()
                                .fill(AppColors.pastelBlue.opacity(0.9))
                                .shadow(color: AppColors.pastelBlue.opacity(0.4), radius: 10)
                        )
                    }
                    .padding(.bottom, 40)
                }
            }

            // Pause/Resume button - bottom left
            VStack {
                Spacer()
                HStack {
                    Button(action: {
                        if tripViewModel.isPaused {
                            tripViewModel.resumeTrip()
                        } else {
                            tripViewModel.pauseTrip()
                        }
                    }) {
                        Image(systemName: tripViewModel.isPaused ? "play.circle.fill" : "pause.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(.white)
                            .padding(12)
                            .background(
                                Circle()
                                    .fill(tripViewModel.isPaused ? AppColors.pastelGreen.opacity(0.8) : AppColors.pastelOrange.opacity(0.8))
                                    .shadow(color: (tripViewModel.isPaused ? AppColors.pastelGreen : AppColors.pastelOrange).opacity(0.5), radius: 10)
                            )
                    }
                    .padding(.leading, 20)
                    .padding(.bottom, 40)
                    Spacer()
                }
            }

            // SOS button - bottom right
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button(action: {
                        showingSOSAlert = true
                        tripViewModel.speak("Emergency services called. 9-1-1.")
                    }) {
                        Text("SOS")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(
                                Capsule()
                                    .fill(Color.red)
                                    .shadow(color: Color.red.opacity(0.6), radius: 12)
                            )
                    }
                    .padding(.trailing, 20)
                    .padding(.bottom, 40)
                }
            }
        }
        .alert("Emergency Services", isPresented: $showingSOSAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("911 has been called.\nHelp is on the way.")
        }
        .onAppear {
            // Load personalized color scheme
            let colorService = ColorSchemeService()
            if let savedScheme = colorService.loadColorScheme() {
                colorScheme = savedScheme
                print("✅ Loaded personalized color scheme in InTripView")
            }

            // Do NOT announce in-trip screen here - it will be announced after trip starts
        }
    }
}

// MARK: - In-Trip Logo View (Smaller)
struct InTripLogoView: View {
    @State private var logoImage: UIImage?

    var body: some View {
        ZStack {
            // White circular background (smaller)
            Circle()
                .fill(Color.white)
                .frame(width: 80, height: 80)
                .shadow(color: Color.white.opacity(0.2), radius: 10, x: 0, y: 5)

            // Logo image
            if let logoImage = logoImage {
                Image(uiImage: logoImage)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 50, height: 50)
            } else {
                // Fallback icon
                Image(systemName: "location.fill.viewfinder")
                    .font(.system(size: 36, weight: .medium))
                    .foregroundColor(AppColors.pastelPurple)
            }
        }
        .onAppear {
            loadLogo()
        }
    }

    private func loadLogo() {
        let logoPath = "/Users/prabhavsingh/Documents/CLASSES/Fall2025/NAVAID/POC_DEMO/demo_data/LOGO/LOGO2.png"

        if let image = UIImage(contentsOfFile: logoPath) {
            self.logoImage = image
        }
    }
}

struct InTripView_Previews: PreviewProvider {
    static var previews: some View {
        InTripView()
            .environmentObject(TripViewModel())
            .preferredColorScheme(.dark)
    }
}
