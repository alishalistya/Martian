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
    
    private var shown: RGBReading {
        viewModel.state == .aiming ? viewModel.liveRGB : viewModel.lockedRGB
    }

    var body: some View {
        ZStack {
            ColorSensorARViewContainer(viewModel: viewModel)
                .ignoresSafeArea()

            VStack {
                HStack {
                    Spacer()
                    if viewModel.state != .aiming {
                        zoomPill
                    }
                }
                Spacer()
            }
            .padding(.top, 12)
            .padding(.trailing, 16)
            
            if viewModel.state == .explaining {
                HStack {
                    Button { viewModel.prevStep() } label: {
                        Image(systemName: "chevron.left.circle.fill")
                            .font(.system(size: 48))
                    }
                    .disabled(isDisabledLeft)
                    .foregroundStyle(isDisabledLeft ? .gray : .white)
                    .padding(.leading, 20)
                    
                    Spacer()
                    
                    Button { viewModel.nextStep() } label: {
                        Image(systemName: "chevron.right.circle.fill")
                            .font(.system(size: 48))
                    }
                    .disabled(isDisabledRight)
                    .foregroundStyle(isDisabledRight ? .gray : .white)
                    .padding(.trailing, 20)
                }
            }
            
            VStack {
                Spacer()
                switch viewModel.state {
                case .aiming:
                    aimingPanel
                case .surfaceLocked:
                    introBubble
                case .explaining:
                    explainPanel
                }
            }
            .padding(.bottom, 50)
        }
    }

    // Panel pas aiming
    private var aimingPanel: some View {
        VStack(spacing: 12) {
            HStack(spacing: 16) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        Color(
                            red: Double(shown.r) / 255,
                            green: Double(shown.g) / 255,
                            blue: Double(shown.b) / 255
                        )
                    )
                    .frame(width: 44, height: 44)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(.white, lineWidth: 1)
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text("Red: \(shown.r)").foregroundStyle(.red)
                    Text("Green: \(shown.g)").foregroundStyle(.green)
                    Text("Blue: \(shown.b)").foregroundStyle(.blue)
                }.font(.headline.monospaced())
            }
            .padding(.horizontal, 20).padding(.vertical, 12)
            .background(.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 12))

            actionButton("Lock Color", .blue) { viewModel.lockSurface() }
        }
    }
    
    private var introBubble: some View {
        VStack(alignment: .leading, spacing: 14){
            Text(
                "This is how my color sensor actually works in real life!\nAmazing, right? How this tiny part can see all kinds of colors!"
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
        VStack(alignment: .leading, spacing: 14) {
            Text(viewModel.currentExplainStep.title)
                .font(.title3.bold())
                .foregroundStyle(.white)
            
            Text(viewModel.currentExplainStep.description)
                .font(.body)
                .foregroundStyle(.white.opacity(0.9))
                .fixedSize(horizontal: false, vertical: true)
            
            HStack(spacing: 12) {
                Spacer()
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
