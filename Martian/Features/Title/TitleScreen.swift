//
//  TitleScreen.swift
//  Martian
//
//  The app's title screen. Shown on every launch — tapping Play starts the
//  mission at its opening story. Deliberately *not* a MissionPhase: the mission
//  is replayable and resettable, this sits in front of it.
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

                PlayButton(action: onPlay)
            }
        }
    }
}

// MARK: - Subviews

private struct PlayButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("Play", systemImage: "play.fill")
                .font(DesignTokens.Typography.buttonLabel)
                .foregroundStyle(DesignTokens.ColorToken.primaryText)
                .padding(.horizontal, DesignTokens.Spacing.xl)
                .glassCapsuleBackground()
        }
        .accessibilityLabel("Play")
        .accessibilityHint("Starts the mission.")
    }
}

#Preview {
    TitleScreen {}
}
