//
//  InstructionBanner.swift
//  Martian
//
//  The bottom-of-screen guidance line shared by the AR phase overlays.
//

import SwiftUI

struct InstructionBanner: View {
    let text: String
    let isReady: Bool

    var body: some View {
        Text(text)
            .font(DesignTokens.Typography.instruction)
            .multilineTextAlignment(.center)
            .foregroundStyle(DesignTokens.ColorToken.primaryText)
            .glassStatusBorder(isReady: isReady)
            .padding(.horizontal, DesignTokens.Spacing.xxl)
            .animation(.easeInOut, value: text)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(text)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        InstructionBanner(text: "Move your device slowly to scan the floor.", isReady: false)
    }
}
