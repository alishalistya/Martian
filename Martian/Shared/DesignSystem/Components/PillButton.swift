//
//  PillButton.swift
//  Martian
//
//  The Palette-vocabulary button, light-filled or overlay-filled.
//

import SwiftUI

struct PillButton: View {
    enum Style {
        case primary
        case secondary

        var foreground: Color {
            switch self {
            case .primary: Palette.textSecondary
            case .secondary: Palette.textPrimary
            }
        }

        var fill: Color {
            switch self {
            case .primary: Palette.backgroundLight
            case .secondary: Palette.backgroundOverlay
            }
        }
    }

    let title: String
    var style: Style = .primary
    var trailingSymbol: String? = nil
    let action: () -> Void

    @Environment(\.layoutScale) private var scale

    private let cornerRadius: CGFloat = 34

    var body: some View {
        Button(action: withButtonTap(action)) { pill }
            .buttonStyle(PillPressStyle())
            // The pill keeps its drawn size; only what can be hit grows, so the
            // design survives a phone without becoming a 26pt target. Both sit
            // outside the label, where the button's own hit test can see them.
            .frame(minWidth: scale.tapTarget(), minHeight: scale.tapTarget())
            .contentShape(Rectangle())
            .accessibilityLabel(title)
    }

    private var pill: some View {
        HStack(spacing: scale(12)) {
            Text(title)

            if let trailingSymbol {
                Image(systemName: trailingSymbol)
            }
        }
        .font(Typography.caption(scale).bold())
        .foregroundStyle(style.foreground)
        .padding(.horizontal, scale(24))
        .padding(.vertical, scale(14))
        .background(style.fill, in: shape)
        // Not `.interactive()`: interactive glass takes the touches over the
        // pill itself, leaving the button only what lands on the text.
        .glassEffect(.clear, in: shape)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: scale(cornerRadius), style: .continuous)
    }
}

/// The press feedback the glass used to give, without the glass taking the tap.
private struct PillPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.easeOut(duration: DesignTokens.Motion.quick / 2), value: configuration.isPressed)
    }
}

#Preview {
    ZStack {
        Color(white: 0.55).ignoresSafeArea()
        HStack(spacing: 40) {
            PillButton(title: "Button") {}
            PillButton(title: "Button", style: .secondary) {}
        }
    }
    .measureViewport()
}
