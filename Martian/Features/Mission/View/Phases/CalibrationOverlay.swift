//
//  CalibrationOverlay.swift
//  Martian
//
//  Mission phase 2: guide the user to scan a surface and place the robot.
//  Only the messaging lives here — the AR layer belongs to MissionView.
//

import SwiftUI

struct CalibrationOverlay: View {
    let phase: CalibrationPhase
    let isCoachingActive: Bool
    let isReticleValid: Bool
    let isPlacementAllowed: Bool

    var body: some View {
        if !isCoachingActive {
            VStack {
                Spacer()
                InstructionBanner(
                    text: bannerText,
                    isReady: isPlacementAllowed
                )
                .padding(.bottom, DesignTokens.Spacing.xxxl)
            }
            .transition(.opacity)
        }
    }

    private var bannerText: String {
        if phase == .aiming && isReticleValid && !isPlacementAllowed {
            return "That's a vertical surface — the robot can only be placed on a floor or tabletop."
        }
        return phase.instruction
    }
}

// MARK: - Subviews
private struct InstructionBanner: View {
    let text: String
    let isReady: Bool

    var body: some View {
        Text(text)
            .font(DesignTokens.Typography.instruction)
            .multilineTextAlignment(.center)
            .foregroundStyle(DesignTokens.ColorToken.primaryText)
            .glassStatusBorder(isReady: isReady)
            .padding(.horizontal, DesignTokens.Spacing.xxl)
            .animation(.easeInOut, value: text)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(text)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        CalibrationOverlay(
            phase: .aiming,
            isCoachingActive: false,
            isReticleValid: true,
            isPlacementAllowed: false
        )
    }
}
