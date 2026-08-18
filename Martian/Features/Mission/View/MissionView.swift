//
//  MissionView.swift
//  Martian
//
//  The mission screen: narrative bookends, and an AR stage in between.
//

import SwiftUI

struct MissionView: View {
    @State private var viewModel = MissionViewModel()
    @Environment(\.layoutScale) private var scale

    var body: some View {
        ZStack {
            // Mounted for the AR phases only, so the session survives their transitions.
            if viewModel.missionPhase.usesAR {
                ARViewContainer(viewModel: viewModel)
                    .ignoresSafeArea()
            }

            // Artwork only, in the AR view's own coordinates — hence no safe area.
            if viewModel.tapPrompt.isVisible {
                TapPromptRipple()
                    .position(viewModel.tapPrompt.screenPoint)
                    .ignoresSafeArea()
                    .transition(.opacity)
            }

            // The visor replaces the phase's own UI for as long as it is up.
            if viewModel.isRobotVisionActive {
                RobotVisionOverlay(onBack: viewModel.exitRobotVision)
            } else {
                phaseContent
            }

            #if DEBUG
            debugPhaseSkip
            #endif

            assembleHint

            if viewModel.missionPhase.usesAR, viewModel.showsToolbox, !viewModel.isRobotVisionActive {
                // No horizontal padding: at full width the bar already fills a large iPad.
                ToolboxBar(
                    collectedParts: viewModel.collectedParts,
                    assembledParts: viewModel.assembledParts,
                    isAssemblyEnabled: viewModel.isAssemblyEnabled,
                    onDrop: viewModel.attemptAssemble
                )
                    .padding(.bottom)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            }
        }
        .environment(viewModel.partOutlines)
        .statusBarHidden()
        // The scene reports the match; collecting the part is the view model's call.
        .onChange(of: viewModel.isCaptureComplete) { _, isComplete in
            guard isComplete else { return }
            viewModel.collectActivePart()
        }
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: viewModel.isCoachingActive)
        .animation(.spring(duration: DesignTokens.Motion.standard), value: viewModel.calibrationPhase)
        .animation(.spring(duration: DesignTokens.Motion.standard), value: viewModel.assemblyStage)
        .animation(.spring(duration: DesignTokens.Motion.standard), value: viewModel.howItWorksStage)
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: viewModel.isPlacementAllowed)
        .animation(.easeInOut(duration: DesignTokens.Motion.standard), value: viewModel.isRobotVisionActive)
        .animation(.easeInOut(duration: DesignTokens.Motion.standard), value: viewModel.currentAside)
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: viewModel.tapPrompt.isVisible)
    }

    /// Points at where the sensor is assembled, until the first part lands.
    /// Full-bleed: the scene projects the anchor into `ARView.bounds`, which is
    /// the whole window, so anything laid out inside the safe area would sit
    /// off by its insets. Artwork only, so bleeding under them is allowed.
    @ViewBuilder
    private var assembleHint: some View {
        if viewModel.missionPhase == .assembly, !viewModel.isRobotVisionActive,
           viewModel.assembleHint.isOnScreen {
            AssembleHereBadge()
                .position(
                    x: viewModel.assembleHint.point.x,
                    y: viewModel.assembleHint.point.y - scale(60)
                )
                .ignoresSafeArea()
        }
    }

    @ViewBuilder
    private var phaseContent: some View {
        switch viewModel.missionPhase {
        case .story:
            StoryScreen(
                line: viewModel.currentStoryLine,
                isScenePlaying: viewModel.isStoryScenePlaying,
                onSceneFinished: viewModel.endStoryScene,
                onContinue: viewModel.advanceStory
            )
        case .calibration:
            CalibrationOverlay(
                phase: viewModel.calibrationPhase,
                isCoachingActive: viewModel.isCoachingActive,
                isReticleValid: viewModel.isReticleValid,
                isPlacementAllowed: viewModel.isPlacementAllowed,
                greetingLine: viewModel.currentGreetingLine,
                showsGreetingNext: !viewModel.isLastGreetingPage,
                onGreetingNext: viewModel.advanceGreeting
            )
        case .assembly:
            AssemblyOverlay(
                stage: viewModel.assemblyStage,
                partTurnHint: viewModel.partTurnHint,
                activePart: viewModel.activePart,
                capture: viewModel.partCapture,
                collectedCount: viewModel.collectedComponentCount,
                isAssemblyComplete: viewModel.isAssemblyComplete,
                isBoardIntroPlaying: viewModel.isBoardIntroPlaying,
                aside: viewModel.currentAside,
                onBeginRepair: viewModel.beginRepair,
                onBeginPartHunt: viewModel.beginPartHunt,
                onCancelCapture: viewModel.cancelCapture,
                onDismissInspection: viewModel.dismissPartInspection,
                onDismissAside: viewModel.dismissAside,
                onContinue: viewModel.advanceMissionPhase
            )
        case .howItWorks:
            HowItWorksOverlay(
                stage: viewModel.howItWorksStage,
                reading: viewModel.displayedRGB,
                step: viewModel.currentExplainStep,
                stepNumber: viewModel.explainStep,
                stepCount: viewModel.explainStepCount,
                isFirstStep: viewModel.isFirstExplainStep,
                isLastStep: viewModel.isLastExplainStep,
                showsZoomTip: viewModel.showsZoomTip,
                showsRotateTip: viewModel.showsRotateTip,
                onEnterExplain: viewModel.enterExplain,
                onNextStep: viewModel.nextExplainStep,
                onPrevStep: viewModel.prevExplainStep,
                onReset: viewModel.resetHowItWorks,
                onContinue: viewModel.advanceMissionPhase
            )
        case .endStory:
            EndStoryScreen()
        }
    }

    #if DEBUG
    // Temporary: jumps past the earlier phases so How It Works is one tap away.
    @ViewBuilder
    private var debugPhaseSkip: some View {
        if viewModel.missionPhase < .howItWorks, !viewModel.isRobotVisionActive {
            CapsuleActionButton(
                title: "Skip to How It Works",
                systemImage: "forward.end.fill",
                horizontalInset: DesignTokens.Spacing.md
            ) {
                viewModel.debugJump(to: .howItWorks)
            }
            .accessibilityHint("Debug control; skips the story, calibration and assembly.")
            .padding(DesignTokens.Spacing.md)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
    #endif
}

#Preview {
    MissionView()
}
