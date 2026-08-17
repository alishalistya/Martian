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
    let isBoardIntroPlaying: Bool
    let onBeginRepair: () -> Void
    let onBeginPartHunt: () -> Void
    let onCancelCapture: () -> Void
    let onContinue: () -> Void

    @Environment(\.layoutScale) private var scale

    var body: some View {
        if stage == .capturingPart, let activePart {
            PartCaptureOverlay(kind: activePart, reading: capture, onCancel: onCancelCapture)
        } else if stage == .intro {
            introContent
        } else if stage == .boardPlaced {
            boardContent
        } else {
            stageContent
        }
    }

    /// The robot asks for help, and the call to action sits clear of its card.
    private var introContent: some View {
        DialogueBox(text: AssemblyScript.intro)
            .padding(.horizontal, scale(DesignTokens.Spacing.xl))
            .padding(.bottom, scale(DesignTokens.Spacing.xxxl))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .overlay(alignment: .trailing) {
                PillButton(
                    title: "Let's fix it!",
                    trailingSymbol: "chevron.right",
                    action: onBeginRepair
                )
                .padding(.trailing, scale(DesignTokens.Spacing.xl))
            }
            .transition(.opacity)
    }

    /// The board presents itself to the camera, then the robot says what it is
    /// for. Nothing is drawn while it does — the screen belongs to the board.
    private var boardContent: some View {
        Group {
            if !isBoardIntroPlaying {
                DialogueBox(
                    text: AssemblyScript.board,
                    title: AssemblyScript.boardTitle,
                    nextTitle: "Continue",
                    showsTitle: true,
                    showsNextButton: true,
                    onNext: onBeginPartHunt
                )
                .padding(.horizontal, scale(DesignTokens.Spacing.xl))
                .padding(.bottom, scale(DesignTokens.Spacing.xxxl))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: DesignTokens.Motion.standard), value: isBoardIntroPlaying)
    }

    private var stageContent: some View {
        VStack(spacing: DesignTokens.Spacing.xl) {
            Spacer()

            InstructionBanner(text: stage.instruction, isReady: stage >= .boardPlaced)

            actionControl
                .padding(.bottom, DesignTokens.Spacing.xxxl)
        }
        .transition(.opacity)
    }

    @ViewBuilder
    private var actionControl: some View {
        switch stage {
        // Drawn by `introContent` and `boardContent`, not by the banner-and-button layout.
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

        case .capturingPart:
            EmptyView()

        case .partsCollected:
            CapsuleActionButton(
                title: "Back to the bench",
                systemImage: "arrow.right",
                style: .primary,
                action: onContinue
            )
        }
    }
}

// MARK: - Subviews

/// How much of the hunt is left to do.
private struct PartsFoundCounter: View {
    let collectedCount: Int

    var body: some View {
        Text("\(collectedCount) of \(PartKind.allCases.count) parts found")
            .font(DesignTokens.Typography.buttonLabel)
            .foregroundStyle(DesignTokens.ColorToken.primaryText)
            .glassCapsuleBackground()
    }
}

/// Points the way back to a part, but only after a grace period.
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
            isBoardIntroPlaying: false,
            onBeginRepair: {},
            onBeginPartHunt: {},
            onCancelCapture: {},
            onContinue: {}
        )
    }
    .measureViewport()
}
