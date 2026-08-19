//
//  StoryScreen.swift
//  Martian
//
//  Mission phase 1: opening narrative. Not an AR phase — this is a full screen
//  with its own background, shown before the camera is ever started. The scene
//  plays first, then one line of story per page; a tap anywhere moves on.
//

import AVFoundation
import SwiftUI

struct StoryScreen: View {
    let line: String
    let isScenePlaying: Bool
    let onSceneFinished: () -> Void
    let onContinue: () -> Void

    @Environment(\.layoutScale) private var scale

    var body: some View {
        ZStack {
            storyContent
            
            if isScenePlaying {
                skipButton
            } else {
                TapAnywhereHint()
            }
        }
        .animation(.easeInOut(duration: DesignTokens.Motion.standard), value: line)
        .animation(.easeInOut(duration: DesignTokens.Motion.standard), value: isScenePlaying)
    }

    private var storyContent: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if isScenePlaying {
                scene
            } else {
                page
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { if !isScenePlaying { withButtonTap(onContinue)() } }
        .accessibilityElement()
        .accessibilityLabel(isScenePlaying ? "Opening scene" : line)
        .accessibilityAddTraits(isScenePlaying ? [] : .isButton)
        .accessibilityHint(isScenePlaying ? "" : "Continues the story.")
    }

    private var skipButton: some View {
        PillButton(title: "Skip", style: .secondary, trailingSymbol: "forward.fill", action: onSceneFinished)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .padding(scale(DesignTokens.Spacing.xl))
            .accessibilityHint("Skips the opening story.")
    }

    private var scene: some View {
        VideoBackgroundView(
            introName: "story_scene",
            fileExtension: "mov",
            isMuted: false,
            onFinished: onSceneFinished
        )
        .ignoresSafeArea()
        .transition(.opacity)
    }

    // Narration rather than the robot talking, so it types out in silence.
    private var page: some View {
        TypedText(text: line, alignment: .center, speaksWhileTyping: false)
            .font(Typography.story(scale))
            .foregroundStyle(Palette.textPrimary)
            .frame(maxWidth: scale(700))
            .id(line)
            .transition(.opacity)
    }
}

#Preview {
    StoryScreen(
        line: StoryScript.pages.last ?? "",
        isScenePlaying: false,
        onSceneFinished: {},
        onContinue: {}
    )
    .measureViewport()
}
