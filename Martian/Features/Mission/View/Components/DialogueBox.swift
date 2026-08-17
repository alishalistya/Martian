//
//  DialogueBox.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 17/08/26.
//

import SwiftUI

private struct TopAccentBar: Shape {
    var slant: CGFloat = 7

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let slant = min(slant, rect.width)

        path.move(to: CGPoint(x: rect.minX + slant * 2, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - slant * 2, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct HatchMarks: Shape {
    var count: Int = 4
    var markWidth: CGFloat = 15
    var spacing: CGFloat = 10
    var slant: CGFloat = 7

    func path(in rect: CGRect) -> Path {
        var path = Path()
        var x = rect.minX

        for _ in 0 ..< count {
            path.move(to: CGPoint(x: x + slant * 2, y: rect.minY))
            path.addLine(to: CGPoint(x: x + slant * 2 + markWidth, y: rect.minY))
            path.addLine(to: CGPoint(x: x + markWidth, y: rect.maxY))
            path.addLine(to: CGPoint(x: x, y: rect.maxY))
            path.closeSubpath()
            x += markWidth + spacing
        }
        return path
    }
}

private struct TrailingBracket: Shape {
    var cornerRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius = min(cornerRadius, min(rect.width, rect.height))

        path.move(to: CGPoint(x: rect.minX + 40, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.minY))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + radius),
            control: CGPoint(x: rect.maxX, y: rect.minY)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        return path
    }
}

private struct DialogueFrame: View {
    var accent: Color
    var cornerRadius: CGFloat = 23
    var lineWidth: CGFloat = 2
    var railHeight: CGFloat = 12
    var bracketInset: CGFloat = 10

    /// Width taken by the five 7pt marks and their 5pt gaps.
    private let hatchWidth: CGFloat = 5 * 12

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(accent, lineWidth: lineWidth)

                HStack(alignment: .top, spacing: -12) {
                    TopAccentBar(slant: railHeight)
                        .fill(accent)
                        .frame(width: max(w * 0.35 - hatchWidth, 0))

                    HatchMarks(slant: railHeight)
                        .fill(accent)
                        .frame(width: hatchWidth)
                }
                .frame(height: railHeight)
                .offset(x: cornerRadius * 2, y: -railHeight / 2)

                TrailingBracket(cornerRadius: 33)
                    .stroke(accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .frame(width: max(w * 0.13, cornerRadius * 1.5), height: h * 0.30)
                    .offset(x: w - max(w * 0.13, cornerRadius * 1.5) + bracketInset, y: -bracketInset)
            }
        }
    }
}

private struct BottomLeadingBracket: Shape {
    var cornerRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius = min(cornerRadius, min(rect.width, rect.height))

        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - radius))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + radius, y: rect.maxY),
            control: CGPoint(x: rect.minX, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        return path
    }
}

private struct DialogueAvatar: View {
    var image: Image
    var accent: Color
    var size: CGFloat
    var cornerRadius: CGFloat = 15
    var lineWidth: CGFloat = 2
    var bracketInset: CGFloat = 10
    var imageMargin: CGFloat = 10

    var body: some View {
        image
            .resizable()
            .scaledToFill()
            .frame(width: size - imageMargin * 2, height: size - imageMargin * 2)
            .clipShape(RoundedRectangle(cornerRadius: max(cornerRadius - imageMargin, 0)))
            .frame(width: size, height: size)
            .background(Palette.backgroundSurface)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(accent, lineWidth: 2)
            )
            .overlay(alignment: .bottomLeading) {
                BottomLeadingBracket(cornerRadius: 21)
                    .stroke(accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .frame(width: size * 0.4, height: size * 0.4)
                    .offset(x: -bracketInset, y: bracketInset)
            }
    }
}

// reusable dialogue card

/// | Variant | `showsAvatar` | `showsTitle` | `showsNextButton` |
/// | ------- | ----------------- | ----------------- | ------------------- |
/// | 1       | `true`        | `false`      | `false`         |
/// | 2       | `true`        | `true`        | `false`         |
/// | 3       | `true`        | `true`        | `true`           |
/// | 4       | `true`        | `false`      | `true`           |
/// | 5       | `false`      | `false`      | `false`         |

struct DialogueBox: View {
    let text: String

    var title: String = ""
    var nextTitle: String = "Next"
    var avatar: Image = Image("avatar")

    var showsAvatar: Bool = true
    var showsTitle: Bool = false
    var showsNextButton: Bool = false

    var accent: Color = Palette.accentDefault
    var cardColor: Color = Palette.backgroundOverlay
    var avatarSize: CGFloat = 200
    var cornerRadius: CGFloat = 23

    var onNext: (() -> Void)? = nil

    /// Optional icon button rendered next to the next button.
    var resetSymbol: String = "arrow.clockwise"
    var resetTint: Color = Palette.accentDefault
    var resetCornerRadius: CGFloat = 24
    var onReset: (() -> Void)? = nil

    private let titleOverhang: CGFloat = 26
    private let buttonOverhang: CGFloat = 30

    private var showsActions: Bool { showsNextButton || onReset != nil }

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            if showsAvatar {
                DialogueAvatar(image: avatar, accent: accent, size: avatarSize)
            }

            card
        }
        .padding(.top, showsTitle ? titleOverhang : 0)
        .padding(.bottom, showsActions ? buttonOverhang : 0)
    }

    private var card: some View {
        Text(text)
            .font(Typography.caption)
            .foregroundStyle(Palette.textPrimary)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 40)
            .padding(.vertical, showsTitle || showsActions ? 50 : 40)
            .background(cardColor, in: RoundedRectangle(cornerRadius: cornerRadius))
            .overlay(DialogueFrame(accent: accent, cornerRadius: cornerRadius))
            .overlay(alignment: .topTrailing) {
                if showsTitle {
                    titleBanner.offset(x: -110, y: -titleOverhang)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if showsActions {
                    actionButtons.offset(y: buttonOverhang)
                }
            }
    }

    private var titleBanner: some View {
        Text(title)
            .font(Typography.caption.bold())
            .foregroundStyle(Palette.textPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 40)
            .padding(.vertical, 9)
            .background(Palette.backgroundInset, in: RoundedRectangle(cornerRadius: 15))
            .overlay(
                RoundedRectangle(cornerRadius: 15)
                    .stroke(Palette.accentDefault, lineWidth: 2)
            )
    }

    private var actionButtons: some View {
        HStack(spacing: 12) {
            if showsNextButton {
                nextButton
            }

            if onReset != nil {
                resetButton
            }
        }
    }

    private var nextButton: some View {
        Button { onNext?() } label: {
            Text(nextTitle)
                .font(Typography.caption.bold())
                .foregroundStyle(Palette.textSecondary)
                .padding(.horizontal, 20)
                .padding(.vertical, 9)
        }
        .buttonStyle(.glass)
    }

    private var resetButton: some View {
        Button { onReset?() } label: {
            Image(systemName: resetSymbol)
                .font(Typography.caption.bold())
                .foregroundStyle(Palette.textPrimary)
                .frame(width: 30, height: 30)
                .padding(5)
        }
        .buttonStyle(.borderedProminent)
        .tint(resetTint)
        .buttonBorderShape(.roundedRectangle(radius: resetCornerRadius))
        .controlSize(.large)
    }
}

private let previewText = """
Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor \
incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis \
nostrud exercitation. Lorem ipsum dolor sit amet, consectetur adipiscing elit.
"""

#Preview("All variants") {
    ScrollView {
        VStack(spacing: 28) {
            DialogueBox(text: previewText)

            DialogueBox(text: previewText, title: "Photodiode Array", showsTitle: true)

            DialogueBox(
                text: previewText,
                title: "Photodiode Array",
                showsTitle: true,
                showsNextButton: true
            )

            DialogueBox(text: previewText, showsNextButton: true)

            DialogueBox(
                text: previewText,
                nextTitle: "Take a closer look",
                showsNextButton: true,
                onReset: {}
            )

            DialogueBox(text: previewText, showsAvatar: false)
        }
        .padding(28)
    }
    .background(Color(white: 0.55))
}
