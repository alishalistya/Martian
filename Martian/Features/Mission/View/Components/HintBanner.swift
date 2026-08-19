//
//  HintBanner.swift
//  Martian
//
//  The hint capsule pinned to the top of the screen while a phase is guiding.
//

import SwiftUI

struct HintBanner: View {
    var accent: Color = Palette.accentDefault
    /// Long copy wraps within the width it is given; a short line keeps to itself.
    var wraps: Bool = false
    let content: () -> Text

    @Environment(\.layoutScale) private var scale

    var body: some View {
        content()
            .font(Typography.caption(scale))
            .foregroundStyle(Palette.textPrimary)
            .multilineTextAlignment(.center)
            // Sized to the copy itself, so it stays on one line.
            .fixedSize(horizontal: !wraps, vertical: true)
            .padding(.horizontal, scale(28))
            .padding(.vertical, scale(DesignTokens.Spacing.lg))
            .background(Palette.backgroundOverlay, in: RoundedRectangle(cornerRadius: scale(24)))
            .overlay(
                RoundedRectangle(cornerRadius: scale(24))
                    .stroke(accent, lineWidth: scale.stroke(1))
            )
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        HintBanner {
            Text("Too far? ")
            + Text("Move closer").fontWeight(.bold)
            + Text(" to match!")
        }
    }
    .measureViewport()
}
