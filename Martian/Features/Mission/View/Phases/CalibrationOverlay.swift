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
    let greetingLine: String
    let showsGreetingNext: Bool
    let onGreetingNext: () -> Void

    @Environment(\.layoutScale) private var scale

    var body: some View {
        if !isCoachingActive {
            Group {
                switch phase {
                case .placed:
                    DialogueBox(
                        text: greetingLine,
                        showsNextButton: showsGreetingNext,
                        onNext: onGreetingNext
                    )
                    .padding(.horizontal, scale(DesignTokens.Spacing.xl))
                    .padding(.bottom, scale(DesignTokens.Spacing.xxxl))

                default:
                    DialogueBox(
                        text: bannerText,
                        showsAvatar: false,
                        textAlignment: .center
                    )
                    .padding(.horizontal, scale(DesignTokens.Spacing.xl))
                    .padding(.bottom, scale(DesignTokens.Spacing.xxxl))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .transition(.opacity)
        }
    }

    private var bannerText: String {
        if phase == .aiming && isReticleValid && !isPlacementAllowed {
            return "You cannot place on a wall... Search for a flat floor!"
        }
        return phase.instruction
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        CalibrationOverlay(
            phase: .placed,
            isCoachingActive: false,
            isReticleValid: true,
            isPlacementAllowed: false,
            greetingLine: GreetingScript.pages[0],
            showsGreetingNext: true,
            onGreetingNext: {}
        )
    }
    .measureViewport()
}
