//
//  AssembleHereBadge.swift
//  Martian
//
//  Points at the board's assembly anchor until the first part lands on it.
//

import SwiftUI

struct AssembleHereBadge: View {
    @Environment(\.layoutScale) private var scale

    var body: some View {
        VStack(spacing: scale(8)) {
            Text("Assemble Here!")
                .font(Typography.caption(scale).bold())
                .foregroundStyle(Palette.accentDefault)
                .padding(.horizontal, scale(20))
                .padding(.vertical, scale(10))
                .background(Palette.backgroundOverlay, in: Capsule())
                .overlay(Capsule().strokeBorder(Palette.accentDefault, lineWidth: scale.stroke(1)))

            Image(systemName: "chevron.down")
                .font(.system(size: scale.type(13), weight: .bold))
                .foregroundStyle(Palette.accentDefault)
                .frame(width: scale(30), height: scale(30))
                .background(Palette.backgroundOverlay, in: Circle())
                .overlay(Circle().strokeBorder(Palette.accentDefault, lineWidth: scale.stroke(1)))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        AssembleHereBadge()
    }
    .measureViewport()
}
