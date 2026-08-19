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
                PlayCircleButton(action: onPlay)
                    .padding(.top, scale(DesignTokens.Spacing.xxxl))
                    .transition(.opacity)
                    .offset(y: scale(60))
            }
        }
        .loopingSound("title_bgm")
        .animation(.easeInOut(duration: DesignTokens.Motion.standard), value: showsPlay)
        .task {
            try? await Task.sleep(for: playDelay)
            showsPlay = true
        }
    }
}

/// The title's own control: an accent-ringed disc with an accent glyph.
private struct PlayCircleButton: View {
    let action: () -> Void

    @Environment(\.layoutScale) private var scale

    private let diameter: CGFloat = 120

    var body: some View {
        Button(action: withButtonTap(action)) {
            Circle()
                .fill(Palette.backgroundSurface)
                .overlay(Circle().stroke(Palette.accentDefault, lineWidth: scale.stroke(1)))
                .overlay {
                    Image(systemName: "play.fill")
                        .font(.system(size: scale(diameter * 0.36)))
                        .foregroundStyle(Palette.accentDefault)
                }
                .frame(width: scale(diameter), height: scale(diameter))
                .shadow(color: .black.opacity(0.35), radius: scale(14), y: scale(6))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Play")
        .accessibilityHint("Starts the mission.")
    }
}

#Preview {
    TitleScreen {}
        .measureViewport()
}
