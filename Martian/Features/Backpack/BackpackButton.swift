//
//  BackpackButton.swift
//  Martian
//
//  Created by Shem Josh Lowell on 07/08/26.
//

import SwiftUI

struct BackpackButton: View {
    let collectedParts: [PartKind]
    @State private var isInventoryPresented = false

    private var collectedCount: Int { collectedParts.count }

    var body: some View {
        Button {
            isInventoryPresented = true
        } label: {
            ZStack(alignment: .topTrailing) {
                Image(systemName: "backpack.fill")
                    .font(DesignTokens.Typography.hudIcon)
                    .foregroundStyle(DesignTokens.ColorToken.primaryText)
                    .glassCircleBackground()

                if collectedCount > 0 {
                    CountBadge(count: collectedCount)
                        .offset(x: DesignTokens.Spacing.sm - 2, y: -(DesignTokens.Spacing.sm - 2))
                }
            }
        }
        .accessibilityLabel("Backpack")
        .accessibilityValue(
            collectedCount == 0
                ? "Empty"
                : "\(collectedCount) component\(collectedCount == 1 ? "" : "s") collected"
        )
        .accessibilityHint("Opens your collected components.")
        .sheet(isPresented: $isInventoryPresented) {
            BackpackInventorySheet(collectedParts: collectedParts)
                .presentationDetents([.medium])
        }
    }
}

private struct CountBadge: View {
    let count: Int

    var body: some View {
        Text("\(count)")
            .badgeStyle()
            .accessibilityHidden(true)
    }
}

private struct BackpackInventorySheet: View {
    let collectedParts: [PartKind]

    var body: some View {
        NavigationStack {
            Group {
                if collectedParts.isEmpty {
                    ContentUnavailableView(
                        "Backpack is Empty",
                        systemImage: "backpack",
                        description: Text("Tap a component in the environment to collect it.")
                    )
                } else {
                    List(collectedParts) { part in
                        CollectedPartRow(kind: part)
                    }
                }
            }
            .navigationTitle("Backpack")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

private struct CollectedPartRow: View {
    let kind: PartKind

    @Environment(PartOutlineLibrary.self) private var outlines: PartOutlineLibrary?

    var body: some View {
        Label {
            Text(kind.displayName)
        } icon: {
            PartSilhouette(contours: outlines?[kind] ?? [])
                .stroke(Color.primary, style: StrokeStyle(lineWidth: DesignTokens.Stroke.emphasized, lineJoin: .round))
                .frame(width: DesignTokens.Size.minTapTarget, height: DesignTokens.Size.minTapTarget)
        }
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        VStack {
            Spacer()
            HStack {
                Spacer()
                BackpackButton(collectedParts: [.ledLights, .photodiode])
                    .padding()
            }
        }
    }
}
