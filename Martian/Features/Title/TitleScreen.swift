//
//  TitleScreen.swift
//  Martian
//
//  Shown on every launch; Play starts the mission at its opening story.
//

import SwiftUI

struct TitleScreen: View {
    let onPlay: () -> Void

    @Environment(\.layoutScale) private var scale

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: scale(DesignTokens.Spacing.xxxl)) {
                Text("Martian")
                    .font(DesignTokens.Typography.appTitle(scale))
                    .foregroundStyle(DesignTokens.ColorToken.primaryText)
                    .accessibilityAddTraits(.isHeader)

                CapsuleActionButton(
                    title: "Play",
                    systemImage: "play.fill",
                    horizontalInset: DesignTokens.Spacing.xl,
                    action: onPlay
                )
                .accessibilityHint("Starts the mission.")
            }
        }
    }
}

#Preview {
    TitleScreen {}
        .measureViewport()
}
