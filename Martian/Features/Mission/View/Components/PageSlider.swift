//
//  PageSlider.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 13/08/26.
//

import SwiftUI

/// Which page of how many, as a counter — "1 / 5".
struct PageSlider: View {
    let total: Int
    let current: Int
    var activeColor: Color = Palette.accentDefault

    @Environment(\.layoutScale) private var scale

    /// How far the separator sits back from the numbers it divides.
    private let separatorOpacity: Double = 0.55

    var body: some View {
        HStack(spacing: scale(10)) {
            Text("\(current)")
            Text("/").foregroundStyle(activeColor.opacity(separatorOpacity))
            Text("\(max(total, 1))")
        }
        // Monospaced digits, so the counter keeps its width as the page turns.
        .font(Typography.label(scale).bold())
        .foregroundStyle(activeColor)
        .contentTransition(.numericText())
        .animation(.easeInOut(duration: 0.2), value: current)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(current) of \(max(total, 1))")
    }
}

#Preview {
    PageSlider(total: 5, current: 1)
        .padding(.horizontal, 16)
        .padding(.vertical, 7)
        .background(Capsule().fill(.white.opacity(0.14)))
        .padding()
        .background(Palette.backgroundSurface)
        .measureViewport()
}
