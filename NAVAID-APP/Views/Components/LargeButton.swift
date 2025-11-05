///
//  LargeButton.swift
//  NavAid
//
//  Accessible large button component for blind users
//

import SwiftUI
import UIKit

struct LargeButton: View {
    let title: String
    let backgroundColor: Color
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: {
            // Haptic feedback on tap
            let impact = UIImpactFeedbackGenerator(style: .medium)
            impact.impactOccurred()

            action()
        }) {
            ZStack {
                // Rounded rectangle with padding
                RoundedRectangle(cornerRadius: 25)
                    .fill(isPressed ? backgroundColor.opacity(0.7) : backgroundColor)
                    .shadow(color: backgroundColor.opacity(0.4), radius: 8, x: 0, y: 4)
                    .padding(8)  // Padding around the button

                Text(title)
                    .font(AppFonts.buttonLabel)
                    .foregroundColor(AppColors.textOnPastel)  // Dark text on pastel colors
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .padding(20)
            }
        }
        .buttonStyle(PlainButtonStyle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    withAnimation(.easeInOut(duration: 0.1)) {
                        isPressed = true
                    }
                }
                .onEnded { _ in
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isPressed = false
                    }
                }
        )
        .accessibilityLabel(title)
        .accessibilityHint("Double tap to activate")
    }
}

struct LargeButton_Previews: PreviewProvider {
    static var previews: some View {
        LargeButton(
            title: "Start Trip",
            backgroundColor: AppColors.primary,
            action: { print("Button tapped") }
        )
        .frame(width: 200, height: 200)
        .preferredColorScheme(.dark)
    }
}
