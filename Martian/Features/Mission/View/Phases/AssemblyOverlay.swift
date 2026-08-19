//
//  AssemblyOverlay.swift
//  Martian
//
//  Mission phase 3: set the board down beside the robot, then hunt the parts.
//  Messaging and flat controls only — the AR layer belongs to MissionView.
//

import SwiftUI

struct AssemblyOverlay: View {
    let stage: AssemblyStage
    let partTurnHint: TurnHint?
    let activePart: PartKind?
    let capture: PartCaptureReading
    let collectedCount: Int
    let assembledCount: Int
    let showsZoomTip: Bool
    let showsRotateTip: Bool
    let isBoardIntroPlaying: Bool
    let aside: AssemblyAside?
    let onBeginRepair: () -> Void
    let onBeginPartHunt: () -> Void
    let onCancelCapture: () -> Void
    let onDismissInspection: () -> Void
    let onDismissAside: () -> Void
    let onContinue: () -> Void
    var onSkipToHowItWorks: () -> Void = {}

    private enum BoardPage: Equatable {
        case workboard
        case missingComponents
        case questIntro
    }

    @Environment(\.layoutScale) private var scale
    @State private var boardPage: BoardPage = .workboard

    var body: some View {
        phaseContent
            .overlay(alignment: .top) { hintLayer }
            #if DEBUG
            .overlay(alignment: .topLeading) { howItWorksSkipButton }
            #endif
    }

    #if DEBUG
    /// Debug control: on to the explainer from wherever the repair has got to,
    /// finished or not. Drawn over every stage, the robot's cards included.
    private var howItWorksSkipButton: some View {
        PillButton(title: "How It Works", style: .secondary, action: onSkipToHowItWorks)
            .padding(scale(DesignTokens.Spacing.xl))
            .accessibilityHint("Debug control; skips to the How It Works phase.")
    }
    #endif

    @ViewBuilder
    private var phaseContent: some View {
        if stage == .capturingPart, let activePart {
            PartCaptureOverlay(kind: activePart, reading: capture, onCancel: onCancelCapture)
        } else if stage == .inspectingPart, let activePart {
            PartInspectOverlay(kind: activePart, onContinue: onDismissInspection)
        } else if let aside {
            asideContent(aside)
        } else if stage == .intro {
            introContent
        } else if stage == .boardPlaced {
            boardContent
        } else {
            stageContent
        }
    }

    private var introContent: some View {
        DialogueBox(
            text: AssemblyScript.intro,
            nextTitle: "Let's fix it!",
            showsNextButton: true,
            onNext: onBeginRepair
        )
        .padding(.horizontal, scale(DesignTokens.Spacing.xxxl))
        .padding(.bottom, scale(DesignTokens.Spacing.xxxl))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .transition(.opacity)
    }

    // The robot stops the hunt to talk about what just landed on the board.
    // A card that asks to be tapped shows no button — the robot itself is it.
    private func asideContent(_ aside: AssemblyAside) -> some View {
        DialogueBox(
            text: aside.line,
            nextTitle: "Continue",
            showsNextButton: !aside.awaitsRobotTap,
            onNext: onDismissAside
        )
        .padding(.horizontal, scale(DesignTokens.Spacing.xxxl))
        .padding(.bottom, scale(DesignTokens.Spacing.xxxl))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .transition(.opacity)
    }

    private var boardContent: some View {
        Group {
            if !isBoardIntroPlaying {
                switch boardPage {
                case .workboard:
                    DialogueBox(
                        text: AssemblyScript.board,
                        title: AssemblyScript.boardTitle,
                        nextTitle: "Continue",
                        showsTitle: true,
                        showsNextButton: true,
                        onNext: { boardPage = .missingComponents }
                    )
                    .padding(.horizontal, scale(DesignTokens.Spacing.xxxl))
                    .padding(.bottom, scale(DesignTokens.Spacing.xxxl))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    .transition(.opacity)

                case .missingComponents:
                    DialogueBox(
                        text: AssemblyScript.missingComponents,
                        nextTitle: "Continue",
                        showsNextButton: true,
                        onNext: { boardPage = .questIntro }
                    )
                    .padding(.horizontal, scale(DesignTokens.Spacing.xxxl))
                    .padding(.bottom, scale(DesignTokens.Spacing.xxxl))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    .transition(.opacity)

                case .questIntro:
                    QuestIntroCard(onStart: onBeginPartHunt)
                        .transition(.opacity)
                }
            }
        }
        .animation(.easeInOut(duration: DesignTokens.Motion.standard), value: isBoardIntroPlaying)
        .animation(.easeInOut(duration: DesignTokens.Motion.standard), value: boardPage)
    }

    private var stageContent: some View {
        VStack {
            if showsZoomTip || showsRotateTip {
                GestureTipsBar(showsZoomTip: showsZoomTip, showsRotateTip: showsRotateTip)
                    .padding(.top, scale(DesignTokens.Spacing.xxxl))
            }

            Spacer()

            actionControl
                .padding(.bottom, DesignTokens.Spacing.xxxl)
        }
        // Full width, or the top hint layer is proposed the counter's width and wraps.
        .frame(maxWidth: .infinity)
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: showsZoomTip)
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: showsRotateTip)
        .transition(.opacity)
    }

    /// Rides above the phase content so it survives the tap that starts a capture:
    /// the instruction is only finished once that first part is actually matched.
    /// One banner at a time — a capture in progress has the more urgent thing to say.
    @ViewBuilder
    private var hintLayer: some View {
        Group {
            if stage == .capturingPart, let guidance = capture.guidance {
                captureHint(guidance)
            } else if collectedCount == 0, stage == .searchingForParts || stage == .capturingPart {
                huntHint
            } else if showsAssembleHint {
                assembleHint
            }
        }
        .padding(.top, scale(DesignTokens.Spacing.xxxl))
        .transition(.opacity)
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: capture.guidance)
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: showsAssembleHint)
    }

    // What to do with a part once it is spotted. The action carries the weight,
    // since the rest is the question it answers.
    private var huntHint: some View {
        HintBanner {
            Text("Spot a component? ")
            + Text("Tap and walk closer").fontWeight(.bold)
            + Text(" to match!")
        }
    }

    /// A part is in hand and none has landed yet, so the drop is the thing left
    /// to learn. Retires on the first one, and stays off any stage showing a card.
    private var showsAssembleHint: Bool {
        collectedCount > 0 && assembledCount == 0 && aside == nil
            && (stage == .searchingForParts || stage == .partsCollected)
    }

    // Where a collected part goes, alongside the badge marking the spot.
    private var assembleHint: some View {
        HintBanner {
            Text("Got a component? ")
            + Text("Drag it from the toolbox").fontWeight(.bold)
            + Text(" to the workboard!")
        }
    }

    // How far off the part is from filling its outline, in the same voice.
    private func captureHint(_ guidance: CaptureGuidance) -> some View {
        HintBanner { captureHintText(guidance) }
    }

    private func captureHintText(_ guidance: CaptureGuidance) -> Text {
        switch guidance {
        case .moveCloser:
            Text("Too far? ")
            + Text("Move closer").fontWeight(.bold)
            + Text(" to match!")

        case .moveBack:
            Text("Too close! ")
            + Text("Step back").fontWeight(.bold)
            + Text(" to match!")
        }
    }

    @ViewBuilder
    private var actionControl: some View {
        switch stage {
        case .intro, .boardPlaced:
            EmptyView()

        case .searchingForParts:
            VStack(spacing: DesignTokens.Spacing.md) {
                PartsFoundCounter(collectedCount: collectedCount)
                PartTurnHintView(hint: partTurnHint)

                #if DEBUG
                CapsuleActionButton(title: "Skip the hunt", action: onContinue)
                    .accessibilityHint("Debug control; leaves the remaining parts behind.")
                #endif
            }

        // The finished sensor's own "Let's see how it works!" button is tracked to where
        // it floats, so it belongs to `MissionView` rather than to this layout.
        case .capturingPart, .partsCollected, .inspectingPart:
            EmptyView()
        }
    }
}

// MARK: - Subviews

private struct QuestIntroCard: View {
    let onStart: () -> Void

    @Environment(\.layoutScale) private var scale

    var body: some View {
        VStack(spacing: scale(DesignTokens.Spacing.md)) {
            Text("Search Component Quest")
                .font(Typography.questTitle(scale))

            Text("Find the components around you and tap them!")
                .font(Typography.caption(scale))

            PillButton(title: "Start", action: onStart)
                .padding(.top, scale(DesignTokens.Spacing.md))
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(Palette.textPrimary)
        .padding(.horizontal, scale(DesignTokens.Spacing.xl))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.4))
    }
}

private struct PartsFoundCounter: View {
    let collectedCount: Int

    var body: some View {
        Text("\(collectedCount) of \(PartKind.allCases.count) parts found")
            .font(DesignTokens.Typography.buttonLabel)
            .foregroundStyle(DesignTokens.ColorToken.primaryText)
            .glassCapsuleBackground()
    }
}

private struct PartTurnHintView: View {
    let hint: TurnHint?

    @State private var hasWaited = false

    var body: some View {
        Group {
            if hasWaited, let hint {
                Label(hint.label, systemImage: hint.systemImage)
                    .font(DesignTokens.Typography.buttonLabel)
                    .foregroundStyle(DesignTokens.ColorToken.primaryText)
                    .glassCapsuleBackground()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: hint)
        .frame(minHeight: DesignTokens.Size.minTapTarget)
        .task {
            try? await Task.sleep(for: PartConfig.hintDelay)
            hasWaited = true
        }
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        AssemblyOverlay(
            stage: .intro,
            partTurnHint: nil,
            activePart: nil,
            capture: .unavailable,
            collectedCount: 0,
            assembledCount: 0,
            showsZoomTip: false,
            showsRotateTip: false,
            isBoardIntroPlaying: false,
            aside: nil,
            onBeginRepair: {},
            onBeginPartHunt: {},
            onCancelCapture: {},
            onDismissInspection: {},
            onDismissAside: {},
            onContinue: {}
        )
    }
    .measureViewport()
}
