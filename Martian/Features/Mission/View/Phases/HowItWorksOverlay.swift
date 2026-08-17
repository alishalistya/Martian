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

    private let accent = Palette.accentDefault

    // The RGB card only returns at the end, once the values have been explained.
    private var showsRGBValue: Bool { stage == .explaining && isLastStep }

    /// On a short window the centred card would land on top of the dialogue box.
    private var isShortViewport: Bool { verticalSizeClass == .compact }

    /// The locked colour sits beside the scene; on a short window the final step's
    /// card joins it there rather than stacking above the step bubble.
    private var showsTrailingRGB: Bool {
        stage == .surfaceLocked || (isShortViewport && showsRGBValue)
    }

    var body: some View {
        ZStack {
            topHints

            if stage == .explaining {
                stepNavigation
            }

            if showsTrailingRGB {
                RGBValueOverlay(reading: reading, accent: accent)
                    .frame(
                        maxWidth: .infinity,
                        maxHeight: .infinity,
                        alignment: isShortViewport ? .topTrailing : .trailing
                    )
                    .padding(.trailing, scale(40))
                    .padding(.top, isShortViewport ? scale(20) : 0)
            }

            bottomPanel
        }
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: showsZoomTip)
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: showsRotateTip)
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: showsRGBValue)
    }

    // MARK: - Aiming

    @ViewBuilder
    private var topHints: some View {
        VStack {
            if stage == .aiming {
                aimingHint
            }

            if stage == .explaining, showsZoomTip || showsRotateTip {
                gestureTips
            }
            Spacer()
        }
        .padding(.top, scale(DesignTokens.Spacing.lg))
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
        .frame(maxWidth: .infinity)
        .padding(.horizontal, scale(28))
        .padding(.vertical, scale(DesignTokens.Spacing.lg))
        .background(Palette.backgroundOverlay, in: RoundedRectangle(cornerRadius: scale(24)))
        .overlay(RoundedRectangle(cornerRadius: scale(24)).stroke(accent, lineWidth: scale.stroke(1)))
    }

    private var gestureTips: some View {
        HStack(spacing: scale(DesignTokens.Spacing.lg)) {
            if showsZoomTip {
                tipLabel("hand.pinch", "Pinch to zoom")
            }

            if showsZoomTip, showsRotateTip {
                Rectangle()
                    .fill(accent)
                    .frame(width: scale.stroke(1), height: scale(22))
            }

            if showsRotateTip {
                tipLabel("hand.draw", "Drag to rotate")
            }
        }
        .padding(.horizontal, scale(DesignTokens.Spacing.xxl))
        .padding(.vertical, scale(DesignTokens.Spacing.md))
        .background(Palette.backgroundOverlay, in: Capsule())
        .overlay(Capsule().stroke(accent, lineWidth: scale.stroke(1)))
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    private func tipLabel(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: scale(DesignTokens.Spacing.sm)) {
            Image(systemName: symbol)
                .foregroundStyle(accent)
            Text(text)
                .foregroundStyle(Palette.textPrimary)
        }
        .font(Typography.caption(scale))
        .fixedSize()
    }

    // MARK: - Explaining

    private var stepNavigation: some View {
        HStack {
            navButton("chevron.left", disabled: isFirstStep, action: onPrevStep)
                .padding(.leading, scale(DesignTokens.Spacing.xl))

            Spacer()

            navButton("chevron.right", disabled: isLastStep, action: onNextStep)
                .padding(.trailing, scale(DesignTokens.Spacing.xl))
        }
    }

    private func navButton(
        _ systemName: String,
        disabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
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
                RGBValueOverlay(reading: reading, accent: accent)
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
                        totalSteps: stepCount
                    )

                    // The explanation is over — on to the mission's last beat.
                    if isLastStep {
                        CapsuleActionButton(
                            title: "Continue",
                            systemImage: "arrow.right",
                            style: .primary,
                            action: onContinue
                        )
                    }
                }
                // The chevrons flank this panel, so it stops short of them.
                .padding(.horizontal, chevronClearance)
            }
        }
        .padding(scale(DesignTokens.Spacing.xxxl))
    }

    /// A short window puts the chevrons alongside the panel, so it stops short of them.
    private var chevronClearance: CGFloat {
        guard isShortViewport else { return scale(DesignTokens.Spacing.xl) }
        return max(scale(68), DesignTokens.Size.minTapTarget) + scale(DesignTokens.Spacing.xl)
    }
}
