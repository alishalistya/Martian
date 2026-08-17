//
//  EndStoryScreen.swift
//  Martian
//
//  Mission phase 5: closing narrative. Not an AR phase — the session has been
//  torn down by the time this appears. Terminal, so it owns no controls: the
//  closing animation plays out and then loops under its own music.
//

import SwiftUI

struct EndStoryScreen: View {
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VideoBackgroundView(introName: "ending", loopName: "ending_loop")
                .ignoresSafeArea()
        }
        .loopingSound("ending_bgm", fileExtension: "mp3")
    }
}

#Preview {
    EndStoryScreen()
        .measureViewport()
}
