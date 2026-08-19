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
                    .frame(width: bracketWidth, height: h * 0.40)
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

    let text: String

    var title: String = ""
    var nextTitle: String = "Next"
    var nextSymbol: String? = nil
    var avatar: Image = Image("avatar")

    var showsAvatar: Bool = true
    var showsTitle: Bool = false
    var showsNextButton: Bool = false

    var textAlignment: TextAlignment = .leading

    var accent: Color = Palette.accentDefault
    var cardColor: Color = Palette.backgroundOverlay
    var avatarSize: CGFloat = 120
    var cornerRadius: CGFloat = 23

    var onNext: (() -> Void)? = nil

    var resetSymbol: String = "arrow.clockwise"
    var resetTint: Color = Palette.accentDefault
    var resetCornerRadius: CGFloat = 24
    var onReset: (() -> Void)? = nil

    /// Types the line out a character at a time; actions wait for it to finish.
    var typesOut: Bool = true
    var charactersPerSecond: Double = DialogueMotion.charactersPerSecond
    /// Plays the robot's chatter for as long as the typing runs.
    var speaksWhileTyping: Bool = true

    @Environment(\.layoutScale) private var scale
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var isTypingComplete = false
    @State private var isTypingRushed = false

    private let titleOverhang: CGFloat = 18
    private let buttonOverhang: CGFloat = 24

    /// What overhangs the card's bottom edge — held back until the line is typed.
    private var showsActions: Bool { hasActions && isTypingComplete }

    private var hasActions: Bool { showsNextButton || showsReset }

    private var showsReset: Bool { onReset != nil }

    private var frameAlignment: Alignment {
        switch textAlignment {
        case .leading: .leading
        case .center: .center
        case .trailing: .trailing
        }
    }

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
        // Reserved whether or not the actions are showing yet, so revealing
        // them does not shift the card.
        .padding(.bottom, hasActions ? scale(buttonOverhang) : 0)
        .dialogueEntrance()
    }

    private var card: some View {
        // The actions go on outside `cardSurface`'s hit shape: they overhang the
        // bottom edge, and a `contentShape` covering them would clip the part
        // that hangs past the card away from every tap.
        cardSurface
            .overlay(alignment: .bottomTrailing) {
                if showsActions {
                    actionButtons
                        .offset(y: scale(buttonOverhang))
                        .transition(.opacity.combined(with: .scale(scale: 0.9)))
                }
            }
            .animation(DialogueMotion.actionsReveal, value: showsActions)
    }

    private var cardSurface: some View {
        TypedText(
            text: text,
            alignment: textAlignment,
            typesOut: typesOut,
            charactersPerSecond: charactersPerSecond,
            speaksWhileTyping: speaksWhileTyping,
            isComplete: $isTypingComplete,
            isRushed: $isTypingRushed
        )
            .font(Typography.caption(scale))
            .foregroundStyle(Palette.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: frameAlignment)
            .padding(scale(30))
            .background(cardColor, in: RoundedRectangle(cornerRadius: scale(cornerRadius)))
            .overlay(DialogueFrame(accent: accent, cornerRadius: cornerRadius))
            .overlay(alignment: .topTrailing) {
                if showsTitle {
                    titleBanner
                        .padding(.trailing, scale(110))
                        .offset(y: -scale(titleOverhang))
                }
            }
            // A tap anywhere on the card hurries the rest of the line along.
            // Gone once the line has landed, so a finished card takes no taps.
            .contentShape(RoundedRectangle(cornerRadius: scale(cornerRadius)))
            .gesture(isTypingComplete ? nil : TapGesture().onEnded { isTypingRushed = true })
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

            if showsReset {
                resetButton
            }
        }
    }

    private var nextButton: some View {
        PillButton(title: nextTitle, trailingSymbol: nextSymbol) { onNext?() }
    }

    private var resetButton: some View {
        Button(action: withButtonTap { onReset?() }) {
            Image(systemName: resetSymbol)
                .font(Typography.caption(scale).bold())
                .foregroundStyle(Palette.textPrimary)
                // Sized to the touch target rather than the glyph: at phone
                // scale the icon alone is a 10pt square.
                .frame(width: scale.tapTarget(), height: scale.tapTarget())
        }
        .buttonStyle(.glass)
        .tint(resetTint)
        .buttonBorderShape(.roundedRectangle(radius: scale(resetCornerRadius)))
        .controlSize(.large)
        .background {
            let shape = RoundedRectangle(cornerRadius: scale(resetCornerRadius))
            ZStack {
                shape.fill(.black)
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
