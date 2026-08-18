//
//  ToolboxBar.swift
//  Martian
//
//  Created by Shem Josh Lowell on 07/08/26.
//

import SwiftUI

/// The always-on inventory: one slot per part, its outline filling in with colour
/// as the part is collected.
struct ToolboxBar: View {
    let collectedParts: [PartKind]

    @Environment(\.layoutScale) private var scale

    var body: some View {
        HStack(spacing: scale(16)) {
            ForEach(PartKind.allCases) { part in
                ToolboxSlot(part: part, isCollected: collectedParts.contains(part))
            }
        }
        .padding(scale(16))
        .background(
            RoundedRectangle(cornerRadius: scale(26), style: .continuous)
                .fill(Palette.backgroundRaised)
        )
        .overlay(
            RoundedRectangle(cornerRadius: scale(26), style: .continuous)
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

/// One toolbox space: the part's dashed outline until it is found, its full-colour
/// art after.
private struct ToolboxSlot: View {
    let part: PartKind
    let isCollected: Bool

    // The space itself, and how far the artwork sits in from its edge.
    private let side: CGFloat = 96
    private let artworkInset: CGFloat = -5

    // The two sets are authored on different canvases, so the full-colour art
    // gets its own multiplier to bring it back in step with the outline.
    private let collectedArtworkScale: CGFloat = 0.7

    @Environment(\.layoutScale) private var scale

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
            .frame(width: scale(side), height: scale(side))
    }

    // Both are drawn and cross-faded, so finding a part reads as it filling in.
    private var content: some View {
        ZStack {
            artwork(part.outlineImageName).opacity(isCollected ? 0 : 1)
            artwork(part.collectedImageName)
                .scaleEffect(collectedArtworkScale)
                .opacity(isCollected ? 1 : 0)
        }
        .padding(scale(artworkInset))
        .animation(.easeInOut(duration: DesignTokens.Motion.standard), value: isCollected)
    }

    private func artwork(_ name: String) -> some View {
        Image(name)
            .resizable()
            .scaledToFit()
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
