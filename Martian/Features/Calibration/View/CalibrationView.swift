//
//  CalibrationView.swift
//  ARColorSensor
//
//  Step 1: Environment calibration screen.
//

import SwiftUI

struct CalibrationView: View {
    @State private var viewModel = CalibrationViewModel()

    var body: some View {
        ZStack {
            ARViewContainer(viewModel: viewModel)
                .ignoresSafeArea()

            // ARCoachingOverlayView already owns "move your device to scan" messaging.
            // We only add our own banner for what it doesn't cover: telling the user
            // to position the marker and tap, plus calling out when they're aiming at
            // a vertical surface (tracked, but never a valid placement target).
            if !viewModel.isCoachingActive && viewModel.phase != .placed {
                VStack {
                    Spacer()
                    InstructionBanner(
                        text: bannerText,
                        isReady: viewModel.isPlacementAllowed
                    )
                    .padding(.bottom, DesignTokens.Spacing.xxxl)
                }
                .transition(.opacity)
            }

            if viewModel.isStationPlaced {
                VStack {
                    HStack {
                        Spacer()
                        RecalibrateButton(action: viewModel.resetCalibration)
                            .padding()
                    }
                    Spacer()
                }
            }

            // Backpack HUD: fixed to the screen (not the AR world), bottom-right,
            // so the user can open it at any time regardless of where they're looking.
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    BackpackHUDView(collectedCount: viewModel.collectedComponentCount)
                        .padding()
                }
            }
        }
        .statusBarHidden()
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: viewModel.isCoachingActive)
        .animation(.spring(duration: DesignTokens.Motion.standard), value: viewModel.phase)
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: viewModel.isPlacementAllowed)
    }

    /// Overrides the phase's default instruction when the marker is currently
    /// resting on a surface that's tracked but not placeable (a wall).
    private var bannerText: String {
        if viewModel.phase == .aiming && viewModel.isReticleValid && !viewModel.isPlacementAllowed {
            return "That's a vertical surface — the robot can only be placed on a floor or tabletop."
        }
        return viewModel.phase.instruction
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

private struct RecalibrateButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("Recalibrate", systemImage: "arrow.counterclockwise")
                .font(DesignTokens.Typography.buttonLabel)
                .foregroundStyle(DesignTokens.ColorToken.primaryText)
                .glassCapsuleBackground()
        }
        .accessibilityLabel("Recalibrate environment")
        .accessibilityHint("Clears the placed station and restarts surface scanning.")
    }
}

#Preview {
    CalibrationView()
}
