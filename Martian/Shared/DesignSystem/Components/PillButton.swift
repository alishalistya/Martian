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
        Button(action: withButtonTap(action)) {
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
            .glassEffect(.clear.interactive(), in: shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: scale(cornerRadius), style: .continuous)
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
