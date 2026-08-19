//
//  MissionView.swift
//  Martian
//
//  The mission screen: narrative bookends, and an AR stage in between.
//

import SwiftUI

struct MissionView: View {
    var onFinished: () -> Void = {}
    
    @State private var viewModel = MissionViewModel()
    @Environment(\.layoutScale) private var scale

    /// Where the Finish button is drawn, held still between meaningful moves.
    @State private var finishSensorAnchor: CGPoint = .zero

    /// How far the projection must travel before the button follows it.
    private let finishSensorDeadband: CGFloat = 8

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

            // Score: zero-sized views whose only job is to own a looping track for
            // exactly as long as its beat lasts.
            if viewModel.isIdleMusicPlaying {
                Color.clear.frame(width: 0, height: 0)
                    .loopingSound("idle_soundtrack", fileExtension: "mp3", volume: 0.15)
            }

            if viewModel.isHuntMusicPlaying {
                Color.clear.frame(width: 0, height: 0)
                    .loopingSound("component_searching", volume: 0.1)
            }

            if viewModel.isExplainerMusicPlaying {
                Color.clear.frame(width: 0, height: 0)
                    .loopingSound("how_it_works", volume: 0.2)
            }

            // The visor replaces the phase's own UI for as long as it is up.
            if viewModel.isRobotVisionActive {
                RobotVisionOverlay(
                    line: viewModel.robotVisionLine,
                    onBack: viewModel.exitRobotVision
                )
            } else {
                phaseContent
            }

            assembleHint

            if !viewModel.isRobotVisionActive {
                finishSensorPrompt
                finishSensorButton
            }

            if viewModel.missionPhase.usesAR, viewModel.showsToolbox, !viewModel.isRobotVisionActive {
                // No horizontal padding: at full width the bar already fills a large iPad.
                ToolboxBar(
                    collectedParts: viewModel.collectedParts,
                    assembledParts: viewModel.assembledParts,
                    isAssemblyEnabled: viewModel.isAssemblyEnabled,
                    onDrop: viewModel.attemptAssemble
                )
                    .padding(.bottom, 40)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            }
        }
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
        .animation(.easeInOut(duration: DesignTokens.Motion.standard), value: viewModel.isInspectingSensor)
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: viewModel.tapPrompt.isVisible)
    }

    /// Points at where the sensor is assembled, until the first part lands.
    /// Full-bleed: the scene projects the anchor into `ARView.bounds`, which is
    /// the whole window, so anything laid out inside the safe area would sit
    /// off by its insets. Artwork only, so bleeding under them is allowed.
    @ViewBuilder
    private var assembleHint: some View {
        if viewModel.missionPhase == .assembly, !viewModel.isRobotVisionActive,
           !viewModel.isInspectingSensor, viewModel.assembleHint.isOnScreen {
            AssembleHereBadge()
                .position(
                    x: viewModel.assembleHint.point.x,
                    y: viewModel.assembleHint.point.y - scale(60)
                )
                .ignoresSafeArea()
        }
    }

    /// The robot's last word on the assembly, in the same card it talks in
    /// everywhere else. Its question is answered by the button tracked to the
    /// sensor, so the card shows no button of its own.
    @ViewBuilder
    private var finishSensorPrompt: some View {
        if viewModel.isInspectingSensor {
            DialogueBox(text: AssemblyScript.sensorComplete)
                .padding(.horizontal, scale(DesignTokens.Spacing.xxxl))
                .padding(.bottom, scale(DesignTokens.Spacing.xxxl))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .transition(.opacity)
        }
    }

    /// Ends the assembly, from over the sensor it finishes. The scene tracks
    /// the same anchor the badge used, so the button follows the sensor as it
    /// floats — but it is something to tap, so it is laid out *inside* the safe
    /// area: the point arrives in the window's coordinates, so the layer's own
    /// origin comes off it and the result is kept clear of the edges.
    @ViewBuilder
    private var finishSensorButton: some View {
        if viewModel.isInspectingSensor, viewModel.assembleHint.isOnScreen {
            GeometryReader { proxy in
                PillButton(title: "Let's see how it works!", action: viewModel.advanceMissionPhase)
                    .position(finishSensorPoint(in: proxy))
            }
            .transition(.opacity)
            // The scene reprojects every frame, and a button that drifts under
            // the finger loses the tap: it only follows once the move is real.
            .onAppear { finishSensorAnchor = viewModel.assembleHint.point }
            .onChange(of: viewModel.assembleHint.point) { _, point in
                let moved = hypot(point.x - finishSensorAnchor.x, point.y - finishSensorAnchor.y)
                guard moved > scale(finishSensorDeadband) else { return }

                finishSensorAnchor = point
            }
        }
    }

    private func finishSensorPoint(in proxy: GeometryProxy) -> CGPoint {
        let frame = proxy.frame(in: .global)
        let margin = scale(80)
        let point = CGPoint(
            x: finishSensorAnchor.x - frame.minX,
            y: finishSensorAnchor.y - frame.minY - scale(80)
        )

        return CGPoint(
            x: min(max(point.x, margin), max(frame.width - margin, margin)),
            y: min(max(point.y, margin), max(frame.height - margin, margin))
        )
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
                assembledCount: viewModel.assembledParts.count,
                showsZoomTip: viewModel.showsZoomTip,
                showsRotateTip: viewModel.showsRotateTip,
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
                onAttachSensor: viewModel.attachSensor
            )
        case .endStory:
                EndStoryScreen(onReturnHome: onFinished)
        }
    }
}

#Preview {
    MissionView()
}
