///
//  HapticFeedbackView.swift
//  NavAid
//
//  Beautiful Siri-style glow effect for haptic feedback
//

import SwiftUI

struct HapticFeedbackView: View {
    let pattern: HapticPattern

    @State private var glowOpacity: Double = 0.0
    @State private var glowScale: CGFloat = 1.0

    var body: some View {
        ZStack {
            // Full screen glow around phone edges
            Rectangle()
                .strokeBorder(
                    LinearGradient(
                        colors: glowColors(),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 12
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .opacity(glowOpacity)
                .scaleEffect(glowScale)
                .blur(radius: 6)
                .shadow(color: glowColors().first?.opacity(0.8) ?? .clear, radius: 40)
                .edgesIgnoringSafeArea(.all)

            // Direction indicator text
            VStack {
                Spacer()

                Text(patternDescription())
                    .font(.system(size: 24, weight: .medium, design: .rounded))
                    .foregroundColor(.white)
                    .padding()
                    .background(
                        Capsule()
                            .fill(Color.black.opacity(0.7))
                    )
                    .opacity(glowOpacity)

                Spacer()
                    .frame(height: 100)
            }
        }
        .onAppear {
            startGlowAnimation()
        }
    }

    private func glowColors() -> [Color] {
        switch pattern {
        case .leftObstacle:
            return [Color.yellow, Color.orange]
        case .rightObstacle:
            return [Color.yellow, Color.orange]
        case .frontObstacle:
            return [Color.red, Color.orange]
        case .trafficLight, .doNotCross:
            return [Color.red, Color.pink]
        case .safeToCross:
            return [Color.green, Color.mint]
        case .navigationTurn:
            return [Color.blue, Color.cyan]
        case .none:
            return [Color.gray]
        }
    }

    private func patternDescription() -> String {
        switch pattern {
        case .leftObstacle:
            return "← Obstacle on Left"
        case .rightObstacle:
            return "Obstacle on Right →"
        case .frontObstacle:
            return "⚠️ Obstacle Ahead"
        case .trafficLight:
            return "🚦 Traffic Light"
        case .safeToCross:
            return "✅ Safe to Cross"
        case .doNotCross:
            return "🛑 Do Not Cross"
        case .navigationTurn:
            return "→ Turn"
        case .none:
            return ""
        }
    }

    private func startGlowAnimation() {
        // Pulse animation - stays visible longer
        withAnimation(.easeInOut(duration: 0.5)) {
            glowOpacity = 1.0
        }

        // Gentle scale pulse
        withAnimation(.easeInOut(duration: 1.5).repeatCount(getPulseCount(), autoreverses: true)) {
            glowScale = 1.05
        }

        // Fade out after duration
        let duration = getVisibilityDuration()
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            withAnimation(.easeOut(duration: 0.8)) {
                glowOpacity = 0.0
            }
        }
    }

    private func getVisibilityDuration() -> Double {
        switch pattern {
        case .leftObstacle, .rightObstacle:
            return 8.0  // 8 seconds - longer visibility
        case .frontObstacle, .trafficLight, .doNotCross:
            return 10.0  // 10 seconds - critical warnings stay even longer
        case .safeToCross:
            return 7.0
        case .navigationTurn:
            return 6.0
        case .none:
            return 0
        }
    }

    private func getPulseCount() -> Int {
        switch pattern {
        case .leftObstacle, .rightObstacle:
            return 2
        case .frontObstacle, .trafficLight, .doNotCross:
            return 3
        case .safeToCross:
            return 2
        case .navigationTurn:
            return 1
        case .none:
            return 0
        }
    }
}

struct HapticFeedbackView_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            HapticFeedbackView(pattern: .frontObstacle)
        }
    }
}
