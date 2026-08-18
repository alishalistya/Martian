//
//  EndStoryScreen.swift
//  Martian
//
//  Mission phase 5: closing narrative. Not an AR phase — the session has been
//  torn down by the time this appears. The closing animation plays out and
//  then loops under its own music; a Home button fades in after a beat so the
//  user is never stuck here, the same way `TitleScreen` fades in Play.
//

import SwiftUI

struct EndStoryScreen: View {
    var onReturnHome: () -> Void = {}

    @Environment(\.layoutScale) private var scale

    /// The ending plays out first; the button joins it once it has landed.
    @State private var showsReturn = false

    private let returnDelay: Duration = .seconds(5)

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VideoBackgroundView(introName: "ending", loopName: "ending_loop")
                .ignoresSafeArea()

            if showsReturn {
                ReturnHomeButton(action: onReturnHome)
                    .padding(.bottom, scale(DesignTokens.Spacing.xxxl))
                    .transition(.opacity)
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
        }
        .loopingSound("ending_bgm", fileExtension: "mp3")
        .animation(.easeInOut(duration: DesignTokens.Motion.standard), value: showsReturn)
        .task {
            try? await Task.sleep(for: returnDelay)
            showsReturn = true
        }
    }
}

/// The ending's own control: mirrors `TitleScreen`'s `PlayCircleButton` so the
/// two bookends read as one vocabulary — a disc with an accent glyph.
private struct ReturnHomeButton: View {
    let action: () -> Void

    @Environment(\.layoutScale) private var scale

    private let diameter: CGFloat = 120

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(Palette.backgroundSurface)
                .overlay(Circle().stroke(Palette.accentDefault, lineWidth: scale.stroke(1)))
                .overlay {
                    Image(systemName: "house.fill")
                        .font(.system(size: scale(diameter * 0.36)))
                        .foregroundStyle(Palette.accentDefault)
                }
                .frame(width: scale(diameter), height: scale(diameter))
                .shadow(color: .black.opacity(0.35), radius: scale(14), y: scale(6))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Back to Home")
        .accessibilityHint("Returns to the title screen.")
    }
}

#Preview {
    EndStoryScreen(onFinish: {})
        .measureViewport()
}
