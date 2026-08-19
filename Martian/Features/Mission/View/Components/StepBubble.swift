//
//  StepBubble.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 13/08/26.
//

import SwiftUI

// trapezoid
struct RibbonShape: Shape {
    var slant: CGFloat = 10

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let slant = min(slant, rect.width / 2)

        path.move(to: CGPoint(x: rect.minX + 2 * slant, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX + slant, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - slant, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct StepBanner: View {
    let title: String
    var fill: Color = Palette.accentDefault
    var textColor: Color = .black

    @Environment(\.layoutScale) private var scale

    var body: some View {
        Text(title)
            .font(Typography.caption(scale).bold())
            .foregroundStyle(textColor)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, scale(24))
            .padding(.vertical, scale(9))
            .background(RibbonShape(slant: scale(10)).fill(fill))
    }
}

struct StepBubble: View {
    let title: String
    let description: String
    let currentStep: Int
    let totalSteps: Int
    var accent: Color = Palette.accentDefault
    var cardColor: Color = Palette.backgroundOverlay

    /// Reported upward so the step chevrons can wait for the line to land.
    var typingComplete: Binding<Bool>? = nil

    @Environment(\.layoutScale) private var scale

    @State private var isTypingRushed = false

    var body: some View {
        VStack(spacing: 0) {
            StepBanner(title: title, fill: accent)
                .zIndex(1)
                .offset(y: scale(20))
                .padding(.horizontal, scale(16))

            VStack(spacing: scale(16)) {
                TypedText(
                    text: description,
                    isComplete: typingComplete,
                    isRushed: $isTypingRushed
                )
                    .font(Typography.caption(scale))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, scale(30))

                PageSlider(total: totalSteps, current: currentStep, activeColor: accent)
                    .padding(.horizontal, scale(16))
                    .padding(.vertical, scale(7))
                    .background(Capsule().fill(.white.opacity(0.14)))
            }
            .padding(.horizontal, scale(30))
            .padding(.bottom, scale(10))
            .background(
                RoundedRectangle(cornerRadius: scale(25))
                    .fill(cardColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: scale(25))
                    .stroke(accent, lineWidth: scale.stroke(1))
            )
        }
        .contentShape(Rectangle())
        .gesture(
            typingComplete?.wrappedValue == false
                ? TapGesture().onEnded { isTypingRushed = true }
                : nil
        )
        .dialogueEntrance()
    }
}

#Preview {
    StepBubble(
        title: "Step 3: Detect the Colors",
        description: "Now my RGB Sensor Chip gets to work! The reflected light enters my sensor, where tiny color filters separate the red, green, and blue light.",
        currentStep: 3,
        totalSteps: 5
    )
    .padding(.horizontal, 20)
    .background(Color(white: 0.15))
    .measureViewport()
}
