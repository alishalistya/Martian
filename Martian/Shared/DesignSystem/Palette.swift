//
//  Palette.swift
//  Martian
//

import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

enum Palette {
    static let textPrimary = Color(hex: 0xFFFFFF)
    static let textSecondary = Color(hex: 0x000000)

    static let backgroundSurface = Color(hex: 0x2F2E3A)
    static let backgroundOverlay = Color(hex: 0x2F2E3A, opacity: 0.75)
    static let backgroundInset = Color(hex: 0x1D1C28)

    static let accentDefault = Color(hex: 0x50E67F)
    static let accentIcon = Color(hex: 0x55D87E)
}
