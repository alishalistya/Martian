//
//  CapsuleActionButton.swift
//  Martian
//
//  The app's one capsule button, glass or accent-filled.
//

import SwiftUI

struct CapsuleActionButton: View {
    enum Style {
        case glass
        case primary
    }

    let title: String
    var systemImage: String?
    var style: Style = .glass
    var horizontalInset: CGFloat = 0
    let action: () -> Void

    var body: some View {
        Button(action: withButtonTap(action)) {
            styledLabel
        }
        .accessibilityLabel(title)
    }

    @ViewBuilder
    private var styledLabel: some View {
        let base = label
            .font(DesignTokens.Typography.buttonLabel)
            .foregroundStyle(DesignTokens.ColorToken.primaryText)
            .padding(.horizontal, horizontalInset)

        switch style {
        case .glass:
            base.glassCapsuleBackground()
        case .primary:
            base.primaryActionCapsuleBackground()
        }
    }

    @ViewBuilder
    private var label: some View {
        if let systemImage {
            Label(title, systemImage: systemImage)
        } else {
            Text(title)
        }
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        VStack(spacing: DesignTokens.Spacing.lg) {
            CapsuleActionButton(title: "Recalibrate", systemImage: "arrow.counterclockwise") {}
            CapsuleActionButton(title: "Let's fix it!", systemImage: "wrench.and.screwdriver.fill", style: .primary) {}
            CapsuleActionButton(title: "Skip for now") {}
        }
    }
}
