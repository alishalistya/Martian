//
//  EndStoryScreen.swift
//  Martian
//
//  Mission phase 5: closing narrative. Not an AR phase — the session has been
//  torn down by the time this appears. The closing animation plays out and then
//  loops under its own music; after a beat the whole screen becomes the way out,
//  so the user is never stuck here.
//

import SwiftUI

struct EndStoryScreen: View {
    var onReturnHome: () -> Void = {}

    /// The ending plays out first; the way out opens once it has landed, so an
    /// early tap cannot cut the closing short.
    @State private var showsReturn = false

    /// Taking the way out plays the last gag before the title screen returns.
    @State private var isPlayingTroll = false

    private let returnDelay: Duration = .seconds(5)

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if isPlayingTroll {
                trollScene
            } else {
                endingScene
            }
        }
        .animation(.easeInOut(duration: DesignTokens.Motion.standard), value: showsReturn)
        .animation(.easeInOut(duration: DesignTokens.Motion.standard), value: isPlayingTroll)
        .task {
            try? await Task.sleep(for: returnDelay)
            showsReturn = true
        }
    }

    private var endingScene: some View {
        ZStack {
            VideoBackgroundView(introName: "ending", loopName: "ending_loop")
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { if showsReturn { withButtonTap { isPlayingTroll = true }() } }
                .accessibilityElement()
                .accessibilityLabel("Closing scene")
                .accessibilityAddTraits(showsReturn ? .isButton : [])
                .accessibilityHint(showsReturn ? "Returns to the title screen." : "")

            // Its own layer, clear of the safe area the video bleeds under.
            if showsReturn {
                TapAnywhereHint(text: "Tap anywhere to exit")
                    .transition(.opacity)
            }
        }
        // The music belongs to the closing loop alone: it fades out with this
        // branch, leaving the gag clip's own audio to carry that beat.
        .loopingSound("ending_bgm", fileExtension: "mp3")
        .transition(.opacity)
    }

    /// Plays once and then hands over: a clip with no loop reports its own end,
    /// and reports it straight away if it cannot be played at all — so a missing
    /// file leaves the user at the title screen rather than stranded here.
    private var trollScene: some View {
        VideoBackgroundView(introName: "troll_scene", fileExtension: "mov", isMuted: false, onFinished: onReturnHome)
            .ignoresSafeArea()
            .transition(.opacity)
    }
}

#Preview {
    EndStoryScreen()
        .measureViewport()
}
