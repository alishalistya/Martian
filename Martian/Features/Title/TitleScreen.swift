//
//  TitleScreen.swift
//  Martian
//
//  Shown on every launch; Play starts the mission at its opening story.
//

import SwiftUI

struct TitleScreen: View {
    let onPlay: () -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: DesignTokens.Spacing.xxxl) {
                Text("Martian")
                    .font(DesignTokens.Typography.appTitle)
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
}
