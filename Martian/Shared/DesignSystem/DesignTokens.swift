//
//  DesignTokens.swift
//  Martian
//
//  Created by Shem Josh Lowell on 07/08/26.
//

import SwiftUI

enum DesignTokens {

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 24
        static let xxxl: CGFloat = 40
    }

    enum CornerRadius {
        static let medium: CGFloat = 16
    }

    enum Size {
        static let minTapTarget: CGFloat = 44
        static let hudButtonDiameter: CGFloat = 52
        static let badgeMinDiameter: CGFloat = 20
        static let hudIconPointSize: CGFloat = 22
        static let appTitlePointSize: CGFloat = 52
    }

    enum Stroke {
        static let hairline: CGFloat = 1
        static let emphasized: CGFloat = 1.5
    }

    enum Opacity {
        static let subtleBorder: Double = 0.25
        static let dimmedFill: Double = 0.35
        static let mutedFill: Double = 0.6
    }

    enum Motion {
        static let quick: Double = 0.25
        static let standard: Double = 0.35
    }

    enum ColorToken {
        static let readyStatus = Color.green
        static let pendingStatus = Color.orange
        static let badge = Color.red
        static let primaryText = Color.white
        static let hudStroke = Color.white.opacity(Opacity.subtleBorder)
        static let primaryActionFill = Color.accentColor
    }

    enum Typography {
        static func appTitle(_ scale: LayoutScale) -> Font {
            .system(size: scale(Size.appTitlePointSize), weight: .heavy, design: .rounded)
        }
        static let instruction: Font = .subheadline.weight(.medium)
        static let buttonLabel: Font = .subheadline.weight(.semibold)
        static let badgeLabel: Font = .caption2.weight(.bold)
        static let hudIcon: Font = .system(size: Size.hudIconPointSize, weight: .medium)
    }

    enum MaterialToken {
        static let glass: Material = .ultraThinMaterial
    }
}
