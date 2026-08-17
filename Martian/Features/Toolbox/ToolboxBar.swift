//
//  ToolboxBar.swift
//  Martian
//
//  Created by Shem Josh Lowell on 07/08/26.
//

import SwiftUI

/// The always-on inventory: one slot per toolbox space, filled as parts are collected.
struct ToolboxBar: View {
    let collectedParts: [PartKind]

    @Environment(\.layoutScale) private var scale

    // Slots stay fixed; the mission fills them left to right.
    private static let slotCount = 8

    private var slots: [PartKind?] {
        (0 ..< Self.slotCount).map { index in
            index < collectedParts.count ? collectedParts[index] : nil
        }
    }

    var body: some View {
        HStack(spacing: scale(26)) {
            ForEach(Array(slots.enumerated()), id: \.offset) { _, part in
                ToolboxSlot(part: part)
            }
        }
        .padding(scale(29))
        .background(
            RoundedRectangle(cornerRadius: scale(26), style: .continuous)
                .fill(Palette.backgroundRaised)
        )
        .overlay(
            RoundedRectangle(cornerRadius: scale(25), style: .continuous)
                .strokeBorder(Self.edgeHighlight, lineWidth: scale.stroke(1))
                .padding(scale(1))
        )
        .overlay(
            RoundedRectangle(cornerRadius: scale(26), style: .continuous)
                .strokeBorder(Palette.accentDefault, lineWidth: scale.stroke(1))
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Toolbox")
        .accessibilityValue(
            collectedParts.isEmpty
                ? "Empty"
                : collectedParts.map(\.displayName).joined(separator: ", ")
        )
    }

    // The light catching the bar's top and bottom lips.
    private static let edgeHighlight = LinearGradient(
        stops: [
            .init(color: .white.opacity(0.5), location: 0),
            .init(color: .white.opacity(0.05), location: 0.35),
            .init(color: .white.opacity(0.05), location: 0.65),
            .init(color: .white.opacity(0.4), location: 1)
        ],
        startPoint: .top,
        endPoint: .bottom
    )
}

/// One toolbox space, holding a collected part's silhouette once it is filled.
private struct ToolboxSlot: View {
    let part: PartKind?

    @Environment(\.layoutScale) private var scale
    @Environment(PartOutlineLibrary.self) private var outlines: PartOutlineLibrary?

    var body: some View {
        RoundedRectangle(cornerRadius: scale(25), style: .continuous)
            .fill(Palette.backgroundSlot)
            .overlay(
                RoundedRectangle(cornerRadius: scale(24), style: .continuous)
                    .strokeBorder(Self.innerShadow, lineWidth: scale.stroke(1.5))
                    .padding(scale(1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: scale(25), style: .continuous)
                    .strokeBorder(Palette.accentDefault, lineWidth: scale.stroke(1))
            )
            .overlay(content)
            .frame(width: scale(114), height: scale(114))
    }

    @ViewBuilder
    private var content: some View {
        if let part {
            PartSilhouette(contours: outlines?[part] ?? [])
                .stroke(
                    Palette.textPrimary,
                    style: StrokeStyle(lineWidth: scale.stroke(2), lineJoin: .round)
                )
                .padding(scale(20))
        }
    }

    // Recessed: shaded under the top lip, lit along the bottom.
    private static let innerShadow = LinearGradient(
        stops: [
            .init(color: .black.opacity(0.3), location: 0),
            .init(color: .clear, location: 0.5),
            .init(color: .white.opacity(0.16), location: 1)
        ],
        startPoint: .top,
        endPoint: .bottom
    )
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        VStack {
            Spacer()
            ToolboxBar(collectedParts: [.ledLights, .photodiode])
        }
    }
    .measureViewport()
}
