//
//  HomeView.swift
//  NavAid
//
//  Home screen - Horizontal button layout
//

import SwiftUI

struct HomeView: View {
    @EnvironmentObject var tripViewModel: TripViewModel
    @State private var showingSettings = false
    @State private var showingTripSetup = false
    @State private var colorScheme: NavAidColorScheme? = nil
    @State private var isProfileComplete = false
    @State private var showingProfileAlert = false

    var body: some View {
        ZStack {
            // Black background
            Color.black.edgesIgnoringSafeArea(.all)

            VStack(spacing: 0) {
                // Top Settings Button - Functional
                HStack {
                    Spacer()
                    Button(action: {
                        showingSettings = true
                    }) {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.white)
                            .padding()
                            .background(
                                Circle()
                                    .fill(AppColors.pastelBlue.opacity(0.4))
                                    .frame(width: 50, height: 50)
                            )
                    }
                    .padding(.trailing, 20)
                }
                .padding(.top, 20)

                Spacer()

                // Logo Section - Center of screen
                VStack(spacing: 20) {
                    // App Logo with white circular background
                    LogoView()

                    // App Name
                    Text(AppStrings.appName)
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .tracking(1.2)
                }

                Spacer()

                // Bottom Buttons Section - HORIZONTAL LAYOUT
                HStack(spacing: 16) {
                    // Start Trip Button - LEFT - Personalized Color
                    Button(action: {
                        if isProfileComplete {
                            showingTripSetup = true
                        } else {
                            showingProfileAlert = true
                        }
                    }) {
                        VStack(spacing: 12) {
                            Image(systemName: "play.circle.fill")
                                .font(.system(size: 36))
                            Text(AppStrings.startTrip)
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .multilineTextAlignment(.center)
                        }
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 160)
                        .background(
                            RoundedRectangle(cornerRadius: 24)
                                .fill(colorScheme?.startColor ?? Color.green)
                        )
                        .shadow(color: (colorScheme?.startColor ?? Color.green).opacity(0.5), radius: 12, x: 0, y: 6)
                    }

                    // Scene Understanding Button - RIGHT - Personalized Color
                    Button(action: {
                        if isProfileComplete {
                            tripViewModel.performSceneUnderstanding()
                        } else {
                            showingProfileAlert = true
                        }
                    }) {
                        VStack(spacing: 12) {
                            Image(systemName: "eye.circle.fill")
                                .font(.system(size: 36))
                            Text(AppStrings.sceneUnderstanding)
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                        }
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 160)
                        .background(
                            RoundedRectangle(cornerRadius: 24)
                                .fill(colorScheme?.sceneColor ?? AppColors.pastelGreen)
                        )
                        .shadow(color: (colorScheme?.sceneColor ?? AppColors.pastelGreen).opacity(0.5), radius: 12, x: 0, y: 6)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 60)
            }
        }
        .overlay(
            // Skip intro button - appears during intro audio - TOP LEFT
            Group {
                if tripViewModel.isPlayingIntroAudio {
                    VStack {
                        HStack {
                            Button(action: {
                                tripViewModel.stopSpeaking()
                            }) {
                                HStack(spacing: 6) {
                                    Text("Skip")
                                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                                    Image(systemName: "forward.fill")
                                        .font(.system(size: 14))
                                }
                                .foregroundColor(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(
                                    Capsule()
                                        .fill(AppColors.pastelBlue.opacity(0.9))
                                        .shadow(color: AppColors.pastelBlue.opacity(0.4), radius: 8)
                                )
                            }
                            .padding(.leading, 20)
                            .padding(.top, 100)
                            Spacer()
                        }
                        Spacer()
                    }
                }
            }
        )
        .onAppear {
            // Check if user profile is complete - STRICT CHECK
            let profileService = UserProfileService()
            let exists = profileService.profileExists()

            // Also verify the profile can be loaded and has data
            if exists, let profile = try? profileService.loadProfile(), !profile.name.isEmpty {
                isProfileComplete = true
                print("✅ User profile is complete - Name: \(profile.name)")
            } else {
                isProfileComplete = false
                print("⚠️ User profile not complete - BLOCKING features")
            }

            // Load personalized color scheme
            let colorService = ColorSchemeService()
            if let savedScheme = colorService.loadColorScheme() {
                colorScheme = savedScheme
                print("✅ Loaded personalized color scheme")
            }

            // Listen for color scheme updates
            NotificationCenter.default.addObserver(
                forName: NSNotification.Name("ColorSchemeUpdated"),
                object: nil,
                queue: .main
            ) { _ in
                let colorService = ColorSchemeService()
                if let updatedScheme = colorService.loadColorScheme() {
                    colorScheme = updatedScheme
                    print("✅ Auto-reloaded color scheme after update")
                }
            }

            // Only play intro audio on first appearance
            if !tripViewModel.hasPlayedIntro {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    tripViewModel.speakIntro(AppStrings.welcomeMessage)
                }
            }
        }
        .alert("Setup Required", isPresented: $showingProfileAlert) {
            Button("Go to Settings") {
                showingSettings = true
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Please complete your profile setup in Settings before using NavAid features.")
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
                .onDisappear {
                    // Refresh profile status when settings is dismissed
                    let profileService = UserProfileService()
                    isProfileComplete = profileService.profileExists()

                    // Reload color scheme to pick up any changes made in settings
                    let colorService = ColorSchemeService()
                    if let updatedScheme = colorService.loadColorScheme() {
                        colorScheme = updatedScheme
                        print("✅ Reloaded color scheme after settings dismissal")
                    }
                }
        }
        .sheet(isPresented: $showingTripSetup) {
            TripSetupView(onTripReady: { trip in
                // Trip generated successfully - start navigation
                tripViewModel.loadGoogleMapsTrip(trip)
            })
        }
    }
}

// MARK: - Logo View Component
struct LogoView: View {
    @State private var logoImage: UIImage?

    var body: some View {
        ZStack {
            // White circular background
            Circle()
                .fill(Color.white)
                .frame(width: 140, height: 140)
                .shadow(color: Color.white.opacity(0.3), radius: 20, x: 0, y: 10)

            // Logo image (loaded from file)
            if let logoImage = logoImage {
                Image(uiImage: logoImage)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 90, height: 90)
            } else {
                // Fallback icon while loading
                Image(systemName: "figure.walk.motion")
                    .font(.system(size: 60, weight: .medium))
                    .foregroundColor(AppColors.pastelBlue)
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
            print("✅ Logo loaded successfully from \(logoPath)")
        } else {
            print("⚠️ Failed to load logo from \(logoPath)")
        }
    }
}

struct HomeView_Previews: PreviewProvider {
    static var previews: some View {
        HomeView()
            .environmentObject(TripViewModel())
            .preferredColorScheme(.dark)
    }
}
