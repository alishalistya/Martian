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

    private static let tagline = "What if you could give a robot vision?"

    private static let taglineRise: CGFloat = 0.04
    private static let playButtonDrop: CGFloat = 0.18
    private static let taglineMaxWidthFraction: CGFloat = 0.8

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VideoBackgroundView(introName: "title", loopName: "title_loop")
                .ignoresSafeArea()

            if showsPlay {
                GeometryReader { geo in
                    let centre = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)

                    tagline
                        .frame(maxWidth: geo.size.width * Self.taglineMaxWidthFraction)
                        .position(
                            x: centre.x,
                            y: centre.y - geo.size.height * Self.taglineRise
                        )

                    PlayButton(action: onPlay)
                        .position(
                            x: centre.x,
                            y: centre.y + geo.size.height * Self.playButtonDrop
                        )
                }
                .transition(.opacity)
            }
        }
        .loopingSound("title_bgm")
        .animation(.easeInOut(duration: DesignTokens.Motion.standard), value: showsPlay)
        .task {
            try? await Task.sleep(for: playDelay)
            showsPlay = true
        }
    }

    private var tagline: some View {
        TypedText(text: Self.tagline, alignment: .center, speaksWhileTyping: false)
            .font(Typography.caption(scale))
            .foregroundStyle(Palette.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// The title's own control: the button is artwork, so the screen draws no
/// shape of its own — only the width it should occupy.
private struct PlayButton: View {
    let action: () -> Void

    @Environment(\.layoutScale) private var scale
    @State private var isHovering = false

    private let width: CGFloat = 320

    var body: some View {
        // The label is empty because the style owns the artwork: lighting up on
        // a press means reading `isPressed`, and only a ButtonStyle is handed it.
        Button(action: withButtonTap(action)) { EmptyView() }
            .buttonStyle(PlayButtonStyle(width: scale(width), isHovering: isHovering))
            .onHover { isHovering = $0 }
            .accessibilityLabel("Play")
            .accessibilityHint("Starts the mission.")
    }
}

/// Lit by a pointer hovering over it or by a finger holding it down — a touch
/// device never hovers, so the press is what gives it feedback there.
private struct PlayButtonStyle: ButtonStyle {
    let width: CGFloat
    let isHovering: Bool

    @Environment(\.layoutScale) private var scale

    func makeBody(configuration: Configuration) -> some View {
        let isLit = isHovering || configuration.isPressed

        // Both are drawn and cross-faded, so it reads as the button lighting up
        // rather than as one image swapping for another.
        return ZStack {
            artwork("play_button").opacity(isLit ? 0 : 1)
            artwork("play_button_hover").opacity(isLit ? 1 : 0)
        }
        .shadow(color: .black.opacity(0.35), radius: scale(14), y: scale(6))
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: isLit)
    }

    private func artwork(_ name: String) -> some View {
        Image(name)
            .resizable()
            .scaledToFit()
            .frame(width: width)
    }
}

#Preview {
    TitleScreen {}
        .measureViewport()
}
