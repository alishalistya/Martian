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
    let onSkip: () -> Void

    @Environment(\.layoutScale) private var scale

    var body: some View {
        ZStack {
            storyContent

            // A layer of its own, so the artwork can bleed under the safe area
            // while the control stays clear of it — and so the tap-anywhere
            // below does not swallow it, in sight or in VoiceOver.
            skipButton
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
        // A tap skips the scene, then pages the story on.
        .onTapGesture { isScenePlaying ? onSceneFinished() : onContinue() }
        .accessibilityElement()
        .accessibilityLabel(isScenePlaying ? "Opening scene" : line)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(isScenePlaying ? "Skips the scene." : "Continues the story.")
    }

    /// Leaves the opening entirely — the tap-anywhere only pages it forward.
    private var skipButton: some View {
        PillButton(title: "Skip", style: .secondary, trailingSymbol: "forward.fill", action: onSkip)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .padding(scale(DesignTokens.Spacing.xl))
            .accessibilityHint("Skips the opening story.")
    }

    /// Plays once, with its own sound, and hands over when it is done. Fitted
    /// rather than filled: it is authored footage, not a backdrop to crop.
    private var scene: some View {
        VideoBackgroundView(
            introName: "story_scene",
            isMuted: false,
            videoGravity: .resizeAspect,
            onFinished: onSceneFinished
        )
        .ignoresSafeArea()
        .transition(.opacity)
    }

    private var page: some View {
        Text(line)
            .font(Typography.story(scale))
            .foregroundStyle(Palette.textPrimary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: scale(700))
            // Pages dissolve into each other rather than snapping.
            .id(line)
            .transition(.opacity)
    }
}

#Preview {
    StoryScreen(
        line: StoryScript.pages.last ?? "",
        isScenePlaying: false,
        onSceneFinished: {},
        onContinue: {},
        onSkip: {}
    )
    .measureViewport()
}
