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

    /// The wordmark animates in first; the button joins it once it has landed.
    @State private var showsPlay = false

    private let playDelay: Duration = .seconds(5)

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // The opening animation, then its loop, until Play is tapped.
            VideoBackgroundView(introName: "title", loopName: "title_loop")
                .ignoresSafeArea()

            // The wordmark is in the clip, so the screen only owns the button.
            if showsPlay {
                CapsuleActionButton(
                    title: "Play",
                    systemImage: "play.fill",
                    horizontalInset: DesignTokens.Spacing.xl,
                    action: onPlay
                )
                .accessibilityHint("Starts the mission.")
                .padding(.top, scale(DesignTokens.Spacing.xxxl))
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: DesignTokens.Motion.standard), value: showsPlay)
        .task {
            try? await Task.sleep(for: playDelay)
            showsPlay = true
        }
    }
}

#Preview {
    TitleScreen {}
        .measureViewport()
}
