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
    var leadingInset: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius = min(cornerRadius, min(rect.width, rect.height))

        path.move(to: CGPoint(x: rect.minX + min(leadingInset, rect.width), y: rect.minY))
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

    @Environment(\.layoutScale) private var scale

    private var hatchWidth: CGFloat { scale(5 * 12) }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let rail = scale(railHeight)
            let radius = scale(cornerRadius)
            let bracketWidth = max(w * 0.13, radius * 1.5)

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: radius)
                    .stroke(accent, lineWidth: scale.stroke(lineWidth))

                HStack(alignment: .top, spacing: -scale(12)) {
                    TopAccentBar(slant: rail)
                        .fill(accent)
                        .frame(width: max(w * 0.35 - hatchWidth, 0))

                    HatchMarks(markWidth: scale(15), spacing: scale(10), slant: rail)
                        .fill(accent)
                        .frame(width: hatchWidth)
                }
                .frame(height: rail)
                .offset(x: radius * 2, y: -rail / 2)

                TrailingBracket(cornerRadius: scale(33), leadingInset: scale(40))
                    .stroke(accent, style: StrokeStyle(lineWidth: scale.stroke(lineWidth), lineCap: .round))
                    .frame(width: bracketWidth, height: h * 0.30)
                    .offset(x: w - bracketWidth + scale(bracketInset), y: -scale(bracketInset))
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

    @Environment(\.layoutScale) private var scale

    var body: some View {
        let side = scale(size)
        let radius = scale(cornerRadius)
        let margin = scale(imageMargin)

        image
            .resizable()
            .scaledToFill()
            .frame(width: side - margin * 2, height: side - margin * 2)
            .clipShape(RoundedRectangle(cornerRadius: max(radius - margin, 0)))
            .frame(width: side, height: side)
            .background(Palette.backgroundSurface)
            .clipShape(RoundedRectangle(cornerRadius: radius))
            .overlay(
                RoundedRectangle(cornerRadius: radius)
                    .stroke(accent, lineWidth: scale.stroke(lineWidth))
            )
            .overlay(alignment: .bottomLeading) {
                BottomLeadingBracket(cornerRadius: scale(21))
                    .stroke(accent, style: StrokeStyle(lineWidth: scale.stroke(lineWidth), lineCap: .round))
                    .frame(width: side * 0.4, height: side * 0.4)
                    .offset(x: -scale(bracketInset), y: scale(bracketInset))
            }
    }
}

private let resetVeil = Color(hex: 0xE2FFDF, opacity: 0.04)

// reusable dialogue card

/// | Variant | `showsAvatar` | `showsTitle` | `showsNextButton` |
/// | ------- | ----------------- | ----------------- | ------------------- |
/// | 1       | `true`        | `false`      | `false`         |
/// | 2       | `true`        | `true`        | `false`         |
/// | 3       | `true`        | `true`        | `true`           |
/// | 4       | `true`        | `false`      | `true`           |
/// | 5       | `false`      | `false`      | `false`         |

struct DialogueBox: View {

    enum ResetPlacement {
        case belowCard
        case insideCard
    }

    let text: String

    var title: String = ""
    var nextTitle: String = "Next"
    var avatar: Image = Image("avatar")

    var showsAvatar: Bool = true
    var showsTitle: Bool = false
    var showsNextButton: Bool = false

    var textAlignment: TextAlignment = .leading

    var accent: Color = Palette.accentDefault
    var cardColor: Color = Palette.backgroundOverlay
    var avatarSize: CGFloat = 200
    var cornerRadius: CGFloat = 23

    var onNext: (() -> Void)? = nil

    /// Optional icon button rendered next to the next button.
    var resetSymbol: String = "arrow.clockwise"
    var resetTint: Color = Palette.accentDefault
    var resetCornerRadius: CGFloat = 24
    var resetPlacement: ResetPlacement = .belowCard
    var onReset: (() -> Void)? = nil

    @Environment(\.layoutScale) private var scale
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let titleOverhang: CGFloat = 26
    private let buttonOverhang: CGFloat = 30

    /// What overhangs the card's bottom edge; a reset drawn inside it does not.
    private var showsActions: Bool { showsNextButton || showsOverhangingReset }

    private var showsOverhangingReset: Bool { onReset != nil && resetPlacement == .belowCard }

    private var showsInsetReset: Bool { onReset != nil && resetPlacement == .insideCard }

    private var frameAlignment: Alignment {
        switch textAlignment {
        case .leading: .leading
        case .center: .center
        case .trailing: .trailing
        }
    }

    /// A narrow window can't spare the full portrait, so the avatar gives way first.
    private var resolvedAvatarSize: CGFloat {
        horizontalSizeClass == .compact ? avatarSize * 0.7 : avatarSize
    }

    var body: some View {
        HStack(alignment: .center, spacing: scale(16)) {
            if showsAvatar {
                DialogueAvatar(image: avatar, accent: accent, size: resolvedAvatarSize)
            }

            card
        }
        .padding(.top, showsTitle ? scale(titleOverhang) : 0)
        .padding(.bottom, showsActions ? scale(buttonOverhang) : 0)
    }

    private var card: some View {
        Text(text)
            .font(Typography.caption(scale))
            .foregroundStyle(Palette.textPrimary)
            .multilineTextAlignment(textAlignment)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: frameAlignment)
            .padding(.horizontal, scale(40))
            .padding(.vertical, scale(showsTitle || showsActions || showsInsetReset ? 50 : 40))
            .background(cardColor, in: RoundedRectangle(cornerRadius: scale(cornerRadius)))
            .overlay(DialogueFrame(accent: accent, cornerRadius: cornerRadius))
            .overlay(alignment: .topTrailing) {
                if showsTitle {
                    titleBanner
                        .padding(.trailing, scale(110))
                        .offset(y: -scale(titleOverhang))
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if showsActions {
                    actionButtons.offset(y: scale(buttonOverhang))
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if showsInsetReset {
                    resetButton.padding(scale(16))
                }
            }
    }

    private var titleBanner: some View {
        Text(title)
            .font(Typography.caption(scale).bold())
            .foregroundStyle(Palette.textPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, scale(40))
            .padding(.vertical, scale(9))
            .background(Palette.backgroundInset, in: RoundedRectangle(cornerRadius: scale(15)))
            .overlay(
                RoundedRectangle(cornerRadius: scale(15))
                    .stroke(Palette.accentDefault, lineWidth: scale.stroke(2))
            )
    }

    private var actionButtons: some View {
        HStack(spacing: scale(12)) {
            if showsNextButton {
                nextButton
            }

            if showsOverhangingReset {
                resetButton
            }
        }
    }

    private var nextButton: some View {
        PillButton(title: nextTitle) { onNext?() }
    }

    private var resetButton: some View {
        Button { onReset?() } label: {
            Image(systemName: resetSymbol)
                .font(Typography.caption(scale).bold())
                .foregroundStyle(Palette.textPrimary)
                .frame(width: scale(30), height: scale(30))
                .padding(scale(5))
        }
        .buttonStyle(.glass)
        .tint(resetTint)
        .buttonBorderShape(.roundedRectangle(radius: scale(resetCornerRadius)))
        .controlSize(.large)
        .background {
            let shape = RoundedRectangle(cornerRadius: scale(resetCornerRadius))
            ZStack {
                shape.fill(.black)
                shape.fill(resetTint.opacity(0.4))
                shape.fill(resetVeil)
            }
        }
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
    .measureViewport()
}
