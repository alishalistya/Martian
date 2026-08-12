//
//  StoryScreen.swift
//  Martian
//
//  Mission phase 1: opening narrative. Not an AR phase — this is a full screen
//  with its own background, shown before the camera is ever started.
//  Placeholder — wired into MissionView, but has no UI yet.
//

import SwiftUI

struct StoryScreen: View {
    let onContinue: () -> Void

    var body: some View {
        PhasePlaceholder(title: "Story", coversCamera: true, onContinue: onContinue)
    }
}
