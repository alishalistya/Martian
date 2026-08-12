//
//  MissionView.swift
//  Martian
//
//  The mission screen: narrative bookends, and an AR stage in between.
//

import SwiftUI

struct MissionView: View {
    @State private var viewModel = MissionViewModel()

    var body: some View {
        ZStack {
            // Check if the View using AR or not
            if viewModel.missionPhase.usesAR {
                ARViewContainer(viewModel: viewModel)
                    .ignoresSafeArea()
            }

            phaseContent

            if viewModel.missionPhase.usesAR {
                hudChrome
            }
        }
        .statusBarHidden()
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: viewModel.isCoachingActive)
        .animation(.spring(duration: DesignTokens.Motion.standard), value: viewModel.phase)
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: viewModel.isPlacementAllowed)
    }

    @ViewBuilder
    private var phaseContent: some View {
        switch viewModel.missionPhase {
        case .story:
            StoryScreen(onContinue: viewModel.advanceMissionPhase)
        case .calibration:
            CalibrationOverlay(
                phase: viewModel.phase,
                isCoachingActive: viewModel.isCoachingActive,
                isReticleValid: viewModel.isReticleValid,
                isPlacementAllowed: viewModel.isPlacementAllowed
            )
        case .assembly:
            AssemblyOverlay(onContinue: viewModel.advanceMissionPhase)
        case .howItWorks:
            HowItWorksOverlay(onContinue: viewModel.advanceMissionPhase)
        case .endStory:
            EndStoryScreen()
        }
    }

    // If using AR, it will show the backpack and recalibrate button
    @ViewBuilder
    private var hudChrome: some View {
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

        VStack {
            Spacer()
            HStack {
                Spacer()
                BackpackButton(collectedCount: viewModel.collectedComponentCount)
                    .padding()
            }
        }
    }
}

// MARK: - Subviews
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
    MissionView()
}
