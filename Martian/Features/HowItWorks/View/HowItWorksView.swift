//
//  HowItWorksView.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import SwiftUI

struct HowItWorksView: View {
    @StateObject private var viewModel = ColorSensorViewModel()
    private var isDisabledLeft: Bool { viewModel.explainStep == 1 }
    private var isDisabledRight: Bool { viewModel.explainStep == ExplainStepLibrary.steps.count }

    private let accent = Palette.accentDefault

    private let zoomTipSymbol = "hand.pinch"
    private let rotateTipSymbol = "hand.draw"

    private var shown: RGBReading {
        viewModel.state == .aiming ? viewModel.liveRGB : viewModel.lockedRGB
    }

    private var showsRGBValue: Bool {
        viewModel.state == .explaining && viewModel.explainStep == ExplainStepLibrary.steps.count
    }

    var body: some View {
        ZStack {
            ColorSensorARViewContainer(viewModel: viewModel)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture {
                    guard viewModel.state == .aiming else { return }
                    viewModel.lockSurface()
                }

//            VStack {
//                HStack {
//                    Spacer()
//                    if viewModel.state != .aiming {
//                        zoomPill
//                    }
//                }
//                Spacer()
//            }
//            .padding(.top, 12)
//            .padding(.trailing, 16)

            VStack {
                if viewModel.state == .aiming {
                    aimingHint
                }

                if viewModel.state == .explaining,
                   viewModel.showsZoomTip || viewModel.showsRotateTip {
                    gestureTips
                }
                Spacer()
            }
            .padding(.top, 16)
            .padding(.horizontal, 20)
            .animation(.easeInOut(duration: 0.25), value: viewModel.showsZoomTip)
            .animation(.easeInOut(duration: 0.25), value: viewModel.showsRotateTip)

            if viewModel.state == .explaining {
                HStack {
                    navButton("chevron.left", disabled: isDisabledLeft) { viewModel.prevStep() }
                        .padding(.leading, 20)

                    Spacer()

                    navButton("chevron.right", disabled: isDisabledRight) { viewModel.nextStep() }
                        .padding(.trailing, 20)
                }
            }

            VStack(spacing: 0) {
                Spacer()

                if showsRGBValue {
                    RGBValueOverlay(reading: shown, accent: accent)
                    Spacer()
                }

                switch viewModel.state {
                case .aiming:
                    EmptyView()
                case .surfaceLocked:
                    introBubble
                case .explaining:
                    explainPanel
                }
            }
            .padding(40)
            .animation(.easeInOut(duration: 0.2), value: showsRGBValue)
        }
    }

    // Panel pas aiming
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
        .padding(.vertical, 16)
        .background(Palette.backgroundOverlay, in: RoundedRectangle(cornerRadius: 24))
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(accent, lineWidth: 1)
        )
    }

    private var introBubble: some View {
        VStack(alignment: .leading, spacing: 14){
            Text(
                "This is how my color sensor looks like in real life!\nIt's tiny, but it can recognize all kinds of colors. \nAmazing, right?"
            )
            .font(.headline.bold())
            .foregroundStyle(.white)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 12) {
                Spacer()
                actionButton("Take a closer look", .blue) {
                    viewModel.enterExplain()
                }
                actionButton("Reset", .orange) { viewModel.reset() }
            }
        }
        .padding(20)
        .background(
            .black.opacity(0.75),
            in: RoundedRectangle(cornerRadius: 16)
        )
        .padding(.horizontal, 20)
    }

    // Panel pas explaining
    private var explainPanel: some View {
        StepBubble(
            title: viewModel.currentExplainStep.title,
            description: viewModel.currentExplainStep.description,
            currentStep: viewModel.explainStep,
            totalSteps: ExplainStepLibrary.steps.count
        )
        .padding(.horizontal, 20)
    }

    private var gestureTips: some View {
        HStack(spacing: 16) {
            if viewModel.showsZoomTip {
                tipLabel(zoomTipSymbol, "Pinch to zoom")
            }

            if viewModel.showsZoomTip, viewModel.showsRotateTip {
                Rectangle()
                    .fill(accent)
                    .frame(width: 1, height: 22)
            }

            if viewModel.showsRotateTip {
                tipLabel(rotateTipSymbol, "Drag to rotate")
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .background(Palette.backgroundOverlay, in: Capsule())
        .overlay(Capsule().stroke(accent, lineWidth: 1))
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    private func tipLabel(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .foregroundStyle(accent)
            Text(text)
                .foregroundStyle(Palette.textPrimary)
        }
        .font(Typography.caption)
        .fixedSize()
    }

    private func navButton(_ systemName: String,
                            disabled: Bool,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(disabled ? Color.white.opacity(0.3) : accent)
                .frame(width: 68, height: 76)
                .background(
                    RoundedRectangle(cornerRadius: 18)
                        .fill(.black.opacity(disabled ? 0.2 : 0.35))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(.white.opacity(0.12), lineWidth: 1)
                )
        }
        .disabled(disabled)
    }

    private func actionButton(_ title: String, _ color: Color, _ action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(.headline.bold())
            .padding(.horizontal, 28).padding(.vertical, 12)
            .background(color, in: Capsule())
            .foregroundStyle(.white)
    }

    private var zoomPill: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
            Text("\(viewModel.zoomPercent)%")
                .monospacedDigit()
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(.white)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.black.opacity(0.6), in: Capsule())
        .animation(.easeOut(duration: 0.15), value: viewModel.zoomPercent)
    }
}

#Preview {
    HowItWorksView()
}
