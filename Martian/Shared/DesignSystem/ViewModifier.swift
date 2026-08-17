//
//  ViewModifier.swift
//  Martian
//
//  Created by Shem Josh Lowell on 07/08/26.
//

import SwiftUI

struct GlassStatusBorder: ViewModifier {
    let isReady: Bool

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, DesignTokens.Spacing.xl)
            .padding(.vertical, DesignTokens.Spacing.md + DesignTokens.Spacing.xs / 2)
            .background(
                DesignTokens.MaterialToken.glass,
                in: RoundedRectangle(cornerRadius: DesignTokens.CornerRadius.medium)
            )
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.CornerRadius.medium)
                    .stroke(
                        isReady ? DesignTokens.ColorToken.readyStatus : DesignTokens.ColorToken.pendingStatus,
                        lineWidth: DesignTokens.Stroke.emphasized
                    )
            )
    }
}

struct GlassCapsuleBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, DesignTokens.Spacing.lg)
            .frame(minHeight: DesignTokens.Size.minTapTarget)
            .background(DesignTokens.MaterialToken.glass, in: Capsule())
    }
}

struct GlassCircleBackground: ViewModifier {
    var diameter: CGFloat = DesignTokens.Size.hudButtonDiameter

    func body(content: Content) -> some View {
        content
            .frame(width: diameter, height: diameter)
            .background(DesignTokens.MaterialToken.glass, in: Circle())
            .overlay(
                Circle().stroke(DesignTokens.ColorToken.hudStroke, lineWidth: DesignTokens.Stroke.hairline)
            )
    }
}

struct PrimaryActionCircleBackground: ViewModifier {
    var diameter: CGFloat = DesignTokens.Size.primaryActionDiameter

    func body(content: Content) -> some View {
        content
            .frame(width: diameter, height: diameter)
            .background(DesignTokens.ColorToken.primaryActionFill, in: Circle())
            .shadow(radius: DesignTokens.Spacing.xs, y: 2)
    }
}

struct PrimaryActionCapsuleBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, DesignTokens.Spacing.xxl)
            .frame(minHeight: DesignTokens.Size.minTapTarget)
            .background(DesignTokens.ColorToken.primaryActionFill, in: Capsule())
            .shadow(radius: DesignTokens.Spacing.xs, y: 2)
    }
}

struct BadgeStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(DesignTokens.Typography.badgeLabel)
            .foregroundStyle(DesignTokens.ColorToken.primaryText)
            .padding(.horizontal, DesignTokens.Spacing.sm - 2)
            .padding(.vertical, DesignTokens.Spacing.xs / 2)
            .background(DesignTokens.ColorToken.badge, in: Capsule())
            .frame(minWidth: DesignTokens.Size.badgeMinDiameter, minHeight: DesignTokens.Size.badgeMinDiameter)
    }
}

extension View {
    func glassStatusBorder(isReady: Bool) -> some View {
        modifier(GlassStatusBorder(isReady: isReady))
    }

    func glassCapsuleBackground() -> some View {
        modifier(GlassCapsuleBackground())
    }

    func glassCircleBackground(diameter: CGFloat = DesignTokens.Size.hudButtonDiameter) -> some View {
        modifier(GlassCircleBackground(diameter: diameter))
    }

    func primaryActionCircleBackground(diameter: CGFloat = DesignTokens.Size.primaryActionDiameter) -> some View {
        modifier(PrimaryActionCircleBackground(diameter: diameter))
    }

    func primaryActionCapsuleBackground() -> some View {
        modifier(PrimaryActionCapsuleBackground())
    }

    func badgeStyle() -> some View {
        modifier(BadgeStyle())
    }
}
