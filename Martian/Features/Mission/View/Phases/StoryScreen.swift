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

            // A layer of its own, so the artwork can bleed under the safe area
            // while the control stays clear of it — and so it stays reachable
            // in VoiceOver, which collapses the content layer into one element.
            if isScenePlaying {
                skipButton
            } else {
                // Same reason as the Skip button: a layer of its own, clear of
                // the safe area and outside the collapsed accessibility element.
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
        // The scene is watched, not tapped through — only Skip leaves it early.
        .onTapGesture { if !isScenePlaying { onContinue() } }
        .accessibilityElement()
        .accessibilityLabel(isScenePlaying ? "Opening scene" : line)
        .accessibilityAddTraits(isScenePlaying ? [] : .isButton)
        .accessibilityHint(isScenePlaying ? "" : "Continues the story.")
    }

    /// The only way out of the scene before it ends; it lands on the story page.
    private var skipButton: some View {
        PillButton(title: "Skip", style: .secondary, trailingSymbol: "forward.fill", action: onSceneFinished)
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
        onContinue: {}
    )
    .measureViewport()
}
