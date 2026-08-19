//
//  ToolboxBar.swift
//  Martian
//
//  Created by Shem Josh Lowell on 07/08/26.
//

import SwiftUI

/// The always-on inventory: one slot per part, its outline filling in with colour
/// as the part is collected, and dragged out again to assemble it on the board.
/// A part that has landed keeps its colour and is checked off.
struct ToolboxBar: View {
    let collectedParts: [PartKind]
    var assembledParts: Set<PartKind> = []
    var isAssemblyEnabled: Bool = false
    var onDrop: (PartKind, CGPoint) -> Bool = { _, _ in false }

    @Environment(\.layoutScale) private var scale

    var body: some View {
        HStack(spacing: scale(16)) {
            ForEach(PartKind.allCases) { part in
                ToolboxSlot(
                    part: part,
                    isCollected: collectedParts.contains(part),
                    isAssembled: assembledParts.contains(part),
                    isDraggable: isAssemblyEnabled,
                    onDrop: onDrop
                )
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
/// art after — checked off, and no longer draggable, once it is on the board.
private struct ToolboxSlot: View {
    let part: PartKind
    let isCollected: Bool
    let isAssembled: Bool
    let isDraggable: Bool
    let onDrop: (PartKind, CGPoint) -> Bool

    // The space itself, and how far the artwork sits in from its edge.
    private let side: CGFloat = 96
    private let artworkInset: CGFloat = 20

    // The two sets are authored on different canvases, so each gets its own
    // multiplier and they can be brought into step with one another.
    private let outlineArtworkScale: CGFloat = 1
    private let collectedArtworkScale: CGFloat = 1

    @Environment(\.layoutScale) private var scale
    @GestureState private var dragTranslation: CGSize = .zero
    @State private var isDragging = false

    // Colour marks the part as found; it keeps it after landing on the board.
    private var isFilled: Bool { isCollected }

    // Only a part still in hand can be carried out of the toolbox.
    private var canDrag: Bool { isDraggable && isCollected && !isAssembled }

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
            .overlay(alignment: .topTrailing) {
                if isAssembled {
                    assembledCheck
                }
            }
            .animation(.spring(duration: DesignTokens.Motion.standard), value: isAssembled)
            // Lifts the whole slot, so a part dragged out of it is drawn over
            // its neighbours rather than behind the ones to its right.
            .zIndex(isDragging ? 1 : 0)
    }

    // Both are drawn and cross-faded, so finding a part reads as it filling in.
    private var content: some View {
        ZStack {
            artwork(part.outlineImageName)
                .scaleEffect(outlineArtworkScale)
                .opacity(isFilled ? 0 : 1)
            artwork(part.collectedImageName)
                .scaleEffect(collectedArtworkScale)
                .opacity(isFilled ? 1 : 0)
                .offset(dragTranslation)
                .scaleEffect(isDragging ? 1.15 : 1)
                .animation(.spring(duration: DesignTokens.Motion.quick), value: isDragging)
                // Follows the finger exactly, and springs home if it is dropped
                // anywhere but the board.
                .animation(isDragging ? nil : .spring(duration: DesignTokens.Motion.standard),
                           value: dragTranslation)
        }
        .padding(scale(artworkInset))
        .contentShape(Rectangle())
        .gesture(canDrag ? dragGesture(for: part) : nil)
        .animation(.easeInOut(duration: DesignTokens.Motion.standard), value: isFilled)
    }

    /// Rides the slot's own corner, so the space still reads as the part's.
    private var assembledCheck: some View {
        Image(systemName: "checkmark")
            .font(.system(size: scale.type(14), weight: .bold))
            .foregroundStyle(Palette.textSecondary)
            .frame(width: scale(26), height: scale(26))
            .background(Circle().fill(Palette.accentDefault))
            .overlay(Circle().strokeBorder(Palette.backgroundSlot, lineWidth: scale.stroke(1.5)))
            .offset(x: scale(7), y: -scale(7))
            .transition(.scale.combined(with: .opacity))
    }

    private func artwork(_ name: String) -> some View {
        Image(name)
            .resizable()
            .scaledToFit()
    }

    private func dragGesture(for part: PartKind) -> some Gesture {
        DragGesture(minimumDistance: 2, coordinateSpace: .global)
            .updating($dragTranslation) { value, translation, _ in
                translation = value.translation
            }
            .onChanged { _ in isDragging = true }
            .onEnded { value in
                isDragging = false
                _ = onDrop(part, value.location)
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
            ToolboxBar(
                collectedParts: [.ledLights, .photodiode],
                assembledParts: [.photodiode],
                isAssemblyEnabled: true
            )
        }
    }
    .measureViewport()
}
