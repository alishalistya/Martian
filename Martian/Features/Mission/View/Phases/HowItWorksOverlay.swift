//
//  HowItWorksOverlay.swift
//  Martian
//
//  Mission phase 4: read a real colour, then explain how the sensor did it.
//

import SwiftUI

struct HowItWorksOverlay: View {
    let stage: HowItWorksStage
    let reading: RGBReading
    let step: ExplainStepContent
    let stepNumber: Int
    let stepCount: Int
    let isFirstStep: Bool
    let isLastStep: Bool
    let showsZoomTip: Bool
    let showsRotateTip: Bool

    let onEnterExplain: () -> Void
    let onNextStep: () -> Void
    let onPrevStep: () -> Void
    let onReset: () -> Void
    let onContinue: () -> Void

    @Environment(\.layoutScale) private var scale
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    /// The step card types its line out; its controls wait for it to finish.
    @State private var stepTypingComplete = false

    private let accent = Palette.accentDefault

    /// How much bigger the reading card gets on the last step.
    private static let finalStepRGBScale: CGFloat = 1.5

    private var showsRGBValue: Bool { stage == .explaining && isLastStep }

    private var isShortViewport: Bool { verticalSizeClass == .compact }

    private var showsSideRGB: Bool {
        stage == .surfaceLocked || (isShortViewport && showsRGBValue)
    }

    private var showsDoneButton: Bool {
        stage == .explaining && isLastStep && stepTypingComplete
    }

    /// On a short viewport the reading card shares the top-trailing corner with
    /// the done button, so it drops below it rather than under it.
    private var sideRGBTopInset: CGFloat {
        guard isShortViewport, stage != .surfaceLocked else { return 0 }
        return showsDoneButton ? scale(96) : scale(20)
    }

    private var sideRGBAlignment: Alignment {
        if stage == .surfaceLocked { return .leading }
        return isShortViewport ? .topTrailing : .trailing
    }

    var body: some View {
        ZStack {
            topHints

            if stage == .explaining {
                stepNavigation
            }

            if showsDoneButton {
                // Repeat first, then the way on — the explainer can be replayed
                // against a new colour as many times as the user likes.
                HStack(spacing: scale(DesignTokens.Spacing.md)) {
                    PillButton(title: "Try another color", style: .secondary, action: onReset)
                    PillButton(title: "Attach sensor", action: onContinue)
                }
                .padding(.top, scale(DesignTokens.Spacing.xxxl))
                .padding(.trailing, scale(DesignTokens.Spacing.xl))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            }

            if showsSideRGB {
                rgbCard(enlarged: showsRGBValue)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: sideRGBAlignment)
                    .padding(.leading, stage == .surfaceLocked ? scale(40) : 0)
                    .padding(.trailing, stage == .surfaceLocked ? 0 : scale(40))
                    .padding(.top, sideRGBTopInset)
            }

            bottomPanel
        }
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: showsZoomTip)
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: showsRotateTip)
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: showsRGBValue)
        .animation(DialogueMotion.actionsReveal, value: stepTypingComplete)
    }

    /// The reading card, drawn larger on the last step — the values are what
    /// that step is about. Scaling the layout factor grows the type and the
    /// metrics together, unlike a `scaleEffect` over the finished card.
    private func rgbCard(enlarged: Bool) -> some View {
        RGBValueOverlay(reading: reading, accent: accent)
            .environment(
                \.layoutScale,
                enlarged ? LayoutScale(factor: scale.factor * Self.finalStepRGBScale) : scale
            )
    }

    // MARK: - Aiming

    @ViewBuilder
    private var topHints: some View {
        VStack {
            if stage == .aiming {
                aimingHint
            }

            if stage == .explaining, showsZoomTip || showsRotateTip {
                GestureTipsBar(showsZoomTip: showsZoomTip, showsRotateTip: showsRotateTip, accent: accent)
            }
            Spacer()
        }
        .padding(.top, scale(DesignTokens.Spacing.xxxl))
        .padding(.horizontal, scale(DesignTokens.Spacing.xl))
    }

    private var aimingHint: some View {
        (
            Text("Point the reticle at the color you want to detect, then ")
            + Text("tap anywhere on screen").fontWeight(.bold)
            + Text(" to lock.")
        )
        .font(Typography.caption(scale))
        .foregroundStyle(Palette.textPrimary)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, scale(28))
        .padding(.vertical, scale(DesignTokens.Spacing.lg))
        .background(Palette.backgroundOverlay, in: RoundedRectangle(cornerRadius: scale(24)))
        .overlay(RoundedRectangle(cornerRadius: scale(24)).stroke(accent, lineWidth: scale.stroke(1)))
    }

    // MARK: - Explaining

    private var stepNavigation: some View {
        HStack {
            navButton("chevron.left", disabled: isFirstStep || !stepTypingComplete, action: onPrevStep)
                .padding(.leading, scale(DesignTokens.Spacing.xl))

            Spacer()

            navButton("chevron.right", disabled: isLastStep || !stepTypingComplete, action: onNextStep)
                .padding(.trailing, scale(DesignTokens.Spacing.xl))
        }
    }

    private func navButton(
        _ systemName: String,
        disabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: withButtonTap(action)) {
            Image(systemName: systemName)
                .font(.system(size: scale(34), weight: .semibold))
                .foregroundStyle(disabled ? Color.white.opacity(0.3) : accent)
                .frame(
                    width: max(scale(68), DesignTokens.Size.minTapTarget),
                    height: max(scale(76), DesignTokens.Size.minTapTarget)
                )
                .background(
                    RoundedRectangle(cornerRadius: scale(18))
                        .fill(.black.opacity(disabled ? 0.2 : DesignTokens.Opacity.dimmedFill))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: scale(18))
                        .stroke(.white.opacity(0.12), lineWidth: DesignTokens.Stroke.hairline)
                )
        }
        .disabled(disabled)
    }

    // MARK: - Bottom panel

    @ViewBuilder
    private var bottomPanel: some View {
        VStack(spacing: 0) {
            Spacer()

            if showsRGBValue, !isShortViewport {
                rgbCard(enlarged: true)
                Spacer()
            }

            switch stage {
            case .aiming:
                EmptyView()

            case .surfaceLocked:
                DialogueBox(
                    text: "This is what my color sensor really looks like in real life!\nIt's tiny, but it can see all kinds of colors.\nAmazing, right?",
                    nextTitle: "Take a closer look",
                    showsNextButton: true,
                    accent: accent,
                    onNext: onEnterExplain,
                    onReset: onReset
                )

            case .explaining:
                VStack(spacing: scale(DesignTokens.Spacing.lg)) {
                    StepBubble(
                        title: step.title,
                        description: step.description,
                        currentStep: stepNumber,
                        totalSteps: stepCount,
                        typingComplete: $stepTypingComplete
                    )
                }
                .padding(.horizontal, chevronClearance)
            }
        }
        .padding(scale(DesignTokens.Spacing.xxxl))
    }

    private var chevronClearance: CGFloat {
        guard isShortViewport else { return scale(DesignTokens.Spacing.xl) }
        return max(scale(68), DesignTokens.Size.minTapTarget) + scale(DesignTokens.Spacing.xl)
    }
}
