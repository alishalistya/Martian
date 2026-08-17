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

    private let accent = Palette.accentDefault

    // The RGB card only returns at the end, once the values have been explained.
    private var showsRGBValue: Bool { stage == .explaining && isLastStep }

    var body: some View {
        ZStack {
            topHints

            if stage == .explaining {
                stepNavigation
            }

            if stage == .surfaceLocked {
                HStack {
                    Spacer()
                    RGBValueOverlay(reading: reading, accent: accent)
                }
                .padding(.trailing, 40)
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
        .padding(.top, DesignTokens.Spacing.lg)
        .padding(.horizontal, DesignTokens.Spacing.xl)
    }

    private var aimingHint: some View {
        (
            Text("Point the reticle at the color you want to detect, then ")
            + Text("tap anywhere on screen").fontWeight(.bold)
            + Text(" to lock.")
        )
        .font(Typography.caption)
        .foregroundStyle(Palette.textPrimary)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 28)
        .padding(.vertical, DesignTokens.Spacing.lg)
        .background(Palette.backgroundOverlay, in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(accent, lineWidth: 1))
    }

    private var gestureTips: some View {
        HStack(spacing: DesignTokens.Spacing.lg) {
            if showsZoomTip {
                tipLabel("hand.pinch", "Pinch to zoom")
            }

            if showsZoomTip, showsRotateTip {
                Rectangle()
                    .fill(accent)
                    .frame(width: 1, height: 22)
            }

            if showsRotateTip {
                tipLabel("hand.draw", "Drag to rotate")
            }
        }
        .padding(.horizontal, DesignTokens.Spacing.xxl)
        .padding(.vertical, DesignTokens.Spacing.md)
        .background(Palette.backgroundOverlay, in: Capsule())
        .overlay(Capsule().stroke(accent, lineWidth: 1))
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    private func tipLabel(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            Image(systemName: symbol)
                .foregroundStyle(accent)
            Text(text)
                .foregroundStyle(Palette.textPrimary)
        }
        .font(Typography.caption)
        .fixedSize()
    }

    // MARK: - Explaining

    private var stepNavigation: some View {
        HStack {
            navButton("chevron.left", disabled: isFirstStep, action: onPrevStep)
                .padding(.leading, DesignTokens.Spacing.xl)

            Spacer()

            navButton("chevron.right", disabled: isLastStep, action: onNextStep)
                .padding(.trailing, DesignTokens.Spacing.xl)
        }
    }

    private func navButton(
        _ systemName: String,
        disabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(disabled ? Color.white.opacity(0.3) : accent)
                .frame(width: 68, height: 76)
                .background(
                    RoundedRectangle(cornerRadius: 18)
                        .fill(.black.opacity(disabled ? 0.2 : DesignTokens.Opacity.dimmedFill))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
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

            if showsRGBValue {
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
                VStack(spacing: DesignTokens.Spacing.lg) {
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
                .padding(.horizontal, DesignTokens.Spacing.xl)
            }
        }
        .padding(DesignTokens.Spacing.xxxl)
    }
}
