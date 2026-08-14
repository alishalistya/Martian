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
    var fill: Color = Color(red: 0.42, green: 0.86, blue: 0.55)
    var textColor: Color = .black

    var body: some View {
        Text(title)
            .font(.system(.title3, design: .monospaced).bold())
            .foregroundStyle(textColor)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 24)
            .padding(.vertical, 9)
            .background(RibbonShape(slant: 10).fill(fill))
    }
}

struct StepBubble: View {
    let title: String
    let description: String
    let currentStep: Int
    let totalSteps: Int
    var accent: Color = Color(red: 0.42, green: 0.86, blue: 0.55)
    var cardColor: Color = Color(red: 0.2, green: 0.2, blue: 0.22).opacity(0.92)

    var body: some View {
        VStack(spacing: 0) {
            StepBanner(title: title, fill: accent)
                .zIndex(1)
                .offset(y: 20)
                .padding(.horizontal, 16)

            VStack(spacing: 16) {
                Text(description)
                    .font(.system(.body, design: .monospaced))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 40)

                PageSlider(total: totalSteps, current: currentStep, activeColor: accent)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(.white.opacity(0.14)))
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 12)
            .background(
                RoundedRectangle(cornerRadius: 25)
                    .fill(cardColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 25)
                    .stroke(accent, lineWidth: 1)
            )
        }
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
}
