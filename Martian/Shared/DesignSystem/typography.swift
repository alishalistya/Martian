//
//  typography.swift
//  Martian
//
//  Created by Shem Josh Lowell on 07/08/26.
//

import SwiftUI

enum Typography {
    static let title = Font.custom("SudoVar-Bold", size: 65)
    static let caption = Font.custom("SudoVar-Regular", size: 35)
    static let label = Font.custom("SudoVar-Regular", size: 20)
}

extension View {
    func titleText(_ color: Color = Palette.textPrimary) -> some View {
        font(Typography.title).foregroundStyle(color)
    }

    func captionText(_ color: Color = Palette.textPrimary) -> some View {
        font(Typography.caption).foregroundStyle(color)
    }

    func labelText(_ color: Color = Palette.textPrimary) -> some View {
        font(Typography.label).foregroundStyle(color)
    }
}
