///
//  WelcomeView.swift
//  NavAid
//
//  Animated welcome screen shown on app launch
//

import SwiftUI

struct WelcomeView: View {
    @State private var logoScale: CGFloat = 0.5
    @State private var logoOpacity: Double = 0.0
    @State private var textOpacity: Double = 0.0
    @State private var taglineOpacity: Double = 0.0
    @State private var isActive = false
    @State private var logoImage: UIImage?

    var body: some View {
        if isActive {
            // Transition to main content
            ContentView()
        } else {
            ZStack {
                // Black background
                Color.black.edgesIgnoringSafeArea(.all)

                VStack(spacing: 30) {
                    Spacer()

                    // Animated Logo
                    ZStack {
                        // White circular background with glow
                        Circle()
                            .fill(Color.white)
                            .frame(width: 180, height: 180)
                            .shadow(color: Color.white.opacity(0.6), radius: 30, x: 0, y: 0)
                            .scaleEffect(logoScale)
                            .opacity(logoOpacity)

                        // Logo image
                        if let logoImage = logoImage {
                            Image(uiImage: logoImage)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 120, height: 120)
                                .scaleEffect(logoScale)
                                .opacity(logoOpacity)
                        } else {
                            // Fallback icon while loading
                            Image(systemName: "figure.walk.motion")
                                .font(.system(size: 70, weight: .medium))
                                .foregroundColor(AppColors.pastelBlue)
                                .scaleEffect(logoScale)
                                .opacity(logoOpacity)
                        }
                    }

                    // App Name
                    Text(AppStrings.appName)
                        .font(.system(size: 56, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .tracking(2.0)
                        .opacity(textOpacity)

                    // Tagline
                    Text("Navigate with Confidence")
                        .font(.system(size: 20, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.8))
                        .opacity(taglineOpacity)

                    Spacer()
                }
            }
            .onAppear {
                loadLogo()
                startAnimation()
            }
        }
    }

    private func loadLogo() {
        let logoPath = "/Users/prabhavsingh/Documents/CLASSES/Fall2025/NAVAID/POC_DEMO/demo_data/LOGO/LOGO2.png"

        if let image = UIImage(contentsOfFile: logoPath) {
            self.logoImage = image
            print("✅ Welcome screen logo loaded")
        }
    }

    private func startAnimation() {
        // Logo animation - scale and fade in
        withAnimation(.easeOut(duration: 1.0)) {
            logoScale = 1.0
            logoOpacity = 1.0
        }

        // App name fade in
        withAnimation(.easeIn(duration: 0.8).delay(0.5)) {
            textOpacity = 1.0
        }

        // Tagline fade in
        withAnimation(.easeIn(duration: 0.8).delay(1.0)) {
            taglineOpacity = 1.0
        }

        // Transition to main app after 3 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            withAnimation(.easeInOut(duration: 0.5)) {
                isActive = true
            }
        }
    }
}

struct WelcomeView_Previews: PreviewProvider {
    static var previews: some View {
        WelcomeView()
            .preferredColorScheme(.dark)
    }
}
