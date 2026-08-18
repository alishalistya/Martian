//
//  EndStoryScreen.swift
//  Martian
//
//  Mission phase 5: closing narrative. Not an AR phase — the session has been
//  torn down by the time this appears. The closing animation plays out and then
//  loops under its own music; a tap anywhere hands the app back to the title.
//

import SwiftUI

struct EndStoryScreen: View {
    let onFinish: () -> Void

    var body: some View {
        ZStack {
            ZStack {
                Color.black.ignoresSafeArea()

                VideoBackgroundView(introName: "ending", loopName: "ending_loop")
                    .ignoresSafeArea()
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: onFinish)
            .accessibilityElement()
            .accessibilityLabel("Closing scene")
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Returns to the title screen.")

            // Its own layer, clear of the safe area the video bleeds under.
            TapAnywhereHint(text: "Tap anywhere to play again")
        }
        .loopingSound("ending_bgm", fileExtension: "mp3")
    }
}

#Preview {
    EndStoryScreen(onFinish: {})
        .measureViewport()
}
