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

    private let returnDelay: Duration = .seconds(5)

    var body: some View {
        ZStack {
            ZStack {
                Color.black.ignoresSafeArea()

                VideoBackgroundView(introName: "ending", loopName: "ending_loop")
                    .ignoresSafeArea()
            }
            .contentShape(Rectangle())
            .onTapGesture { if showsReturn { withButtonTap(onReturnHome)() } }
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
        .loopingSound("ending_bgm", fileExtension: "mp3")
        .animation(.easeInOut(duration: DesignTokens.Motion.standard), value: showsReturn)
        .task {
            try? await Task.sleep(for: returnDelay)
            showsReturn = true
        }
    }
}

#Preview {
    EndStoryScreen()
        .measureViewport()
}
