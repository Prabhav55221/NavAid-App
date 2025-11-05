//
//  ContentView.swift
//  NavAid
//
//  Main content view with loading screen
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var tripViewModel: TripViewModel
    @State private var showingSplash = true

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if showingSplash {
                // Loading/Splash Screen
                SplashView()
                    .transition(.opacity)
            } else {
                // Main App Content
                if tripViewModel.isInTrip {
                    InTripView()
                        .transition(.opacity)
                } else {
                    HomeView()
                        .transition(.opacity)
                }
            }
        }
        .onAppear {
            // Show splash for 2 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                withAnimation(.easeInOut(duration: 0.6)) {
                    showingSplash = false
                }
            }
        }
    }
}

// MARK: - Splash Screen
struct SplashView: View {
    @State private var scale: CGFloat = 0.8
    @State private var opacity: Double = 0.0
    @State private var logoImage: UIImage?

    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)

            VStack(spacing: 24) {
                // App Logo
                ZStack {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 160, height: 160)
                        .shadow(color: Color.white.opacity(0.4), radius: 30, x: 0, y: 15)

                    // Load actual logo
                    if let logoImage = logoImage {
                        Image(uiImage: logoImage)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 100, height: 100)
                    } else {
                        // Fallback
                        Image(systemName: "figure.walk.motion")
                            .font(.system(size: 70, weight: .medium))
                            .foregroundColor(AppColors.pastelBlue)
                    }
                }
                .scaleEffect(scale)
                .opacity(opacity)

                // App Name
                Text("NavAid")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .tracking(2.0)
                    .opacity(opacity)

                // Tagline
                Text("Vision for Navigation")
                    .font(.system(size: 18, weight: .light, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
                    .tracking(1.5)
                    .opacity(opacity)
            }
        }
        .onAppear {
            loadLogo()
            withAnimation(.easeOut(duration: 0.8)) {
                scale = 1.0
                opacity = 1.0
            }
        }
    }

    private func loadLogo() {
        let logoPath = "/Users/prabhavsingh/Documents/CLASSES/Fall2025/NAVAID/POC_DEMO/demo_data/LOGO/LOGO2.png"
        if let image = UIImage(contentsOfFile: logoPath) {
            self.logoImage = image
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(TripViewModel())
    }
}
