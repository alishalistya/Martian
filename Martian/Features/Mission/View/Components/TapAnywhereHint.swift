//
//  TapAnywhereHint.swift
//  Martian
//
//  The line at the foot of the narrative screens telling the reader the whole
//  screen is the button.
//

import SwiftUI

struct TapAnywhereHint: View {
    var text: String = "Tap anywhere to continue"

    @Environment(\.layoutScale) private var scale
    @State private var isDim = false

    var body: some View {
        Text(text)
            .font(Typography.caption(scale))
            .foregroundStyle(Palette.textPrimary)
            // Breathes rather than sits, so it reads as an invitation.
            .opacity(isDim ? 0.35 : 0.85)
            .padding(.bottom, scale(DesignTokens.Spacing.xxxl))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                    isDim = true
                }
            }
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        TapAnywhereHint()
    }
    .measureViewport()
}
