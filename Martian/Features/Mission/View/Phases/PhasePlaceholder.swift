//
//  PhasePlaceholder.swift
//  Martian
//
//  Temporary scaffolding for phases that have no UI yet, so the mission can be
//  walked end to end on device. Each usage should be deleted as the real phase
//  is built — when nothing references this any more, delete the file too.
//

import SwiftUI

struct PhasePlaceholder: View {
    let title: String

    // Narrative phases have no camera behind them and need their own backdrop.
    var coversCamera: Bool = false
    var onContinue: (() -> Void)?

    var body: some View {
        ZStack {
            if coversCamera {
                Color.black.ignoresSafeArea()
            }

            VStack(spacing: DesignTokens.Spacing.md) {
                Text(title)
                    .font(DesignTokens.Typography.buttonLabel)

                if onContinue != nil {
                    Text("Tap to continue")
                        .font(DesignTokens.Typography.instruction)
                        .opacity(DesignTokens.Opacity.mutedFill)
                }
            }
            .foregroundStyle(DesignTokens.ColorToken.primaryText)
            .padding(DesignTokens.Spacing.xxl)
            .glassCapsuleBackground()
        }
        .contentShape(Rectangle())
        .onTapGesture { onContinue?() }
    }
}

#Preview {
    PhasePlaceholder(title: "Story", coversCamera: true, onContinue: {})
}
