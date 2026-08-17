//
//  StoryScreen.swift
//  Martian
//
//  Mission phase 1: opening narrative. Not an AR phase — this is a full screen
//  with its own background, shown before the camera is ever started. One line
//  of story per page; a tap anywhere moves on.
//

import SwiftUI

struct StoryScreen: View {
    let line: String
    let onContinue: () -> Void

    @Environment(\.layoutScale) private var scale

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            Text(line)
                .font(Typography.story(scale))
                .foregroundStyle(Palette.textPrimary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: scale(700))
                // Pages dissolve into each other rather than snapping.
                .id(line)
                .transition(.opacity)
        }
        .animation(.easeInOut(duration: DesignTokens.Motion.standard), value: line)
        .contentShape(Rectangle())
        .onTapGesture(perform: onContinue)
        .accessibilityElement()
        .accessibilityLabel(line)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Continues the story.")
    }
}

#Preview {
    StoryScreen(line: StoryScript.pages.last ?? "", onContinue: {})
        .measureViewport()
}
