//
//  GestureTipsBar.swift
//  Martian
//
//  Tells the user they can pinch and drag whatever is being shown to them,
//  until they have done each once.
//

import SwiftUI

struct GestureTipsBar: View {
    let showsZoomTip: Bool
    let showsRotateTip: Bool
    var accent: Color = Palette.accentDefault

    @Environment(\.layoutScale) private var scale

    var body: some View {
        HStack(spacing: scale(DesignTokens.Spacing.lg)) {
            if showsZoomTip {
                tipLabel("hand.pinch", "Pinch to zoom")
            }

            if showsZoomTip, showsRotateTip {
                Rectangle()
                    .fill(accent)
                    .frame(width: scale.stroke(1), height: scale(22))
            }

            if showsRotateTip {
                tipLabel("hand.draw", "Drag to rotate")
            }
        }
        .padding(.horizontal, scale(DesignTokens.Spacing.xxl))
        .padding(.vertical, scale(DesignTokens.Spacing.md))
        .background(Palette.backgroundOverlay, in: Capsule())
        .overlay(Capsule().stroke(accent, lineWidth: scale.stroke(1)))
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    private func tipLabel(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: scale(DesignTokens.Spacing.sm)) {
            Image(systemName: symbol)
                .foregroundStyle(accent)
            Text(text)
                .foregroundStyle(Palette.textPrimary)
        }
        .font(Typography.caption(scale))
        .fixedSize()
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        GestureTipsBar(showsZoomTip: true, showsRotateTip: true)
    }
    .measureViewport()
}
