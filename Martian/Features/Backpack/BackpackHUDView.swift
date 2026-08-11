//
//  BackpackHUDView.swift
//  Martian
//
//  Created by Shem Josh Lowell on 07/08/26.
//

import SwiftUI

struct BackpackHUDView: View {
    let collectedCount: Int
    @State private var isInventoryPresented = false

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
            BackpackInventorySheet(collectedCount: collectedCount)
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
    let collectedCount: Int

    var body: some View {
        NavigationStack {
            Group {
                if collectedCount == 0 {
                    ContentUnavailableView(
                        "Backpack is Empty",
                        systemImage: "backpack",
                        description: Text("Tap a component in the environment to collect it.")
                    )
                } else {
                    Text("\(collectedCount) component(s) collected.")
                        .foregroundStyle(.secondary)
                        .padding()
                }
            }
            .navigationTitle("Backpack")
            .navigationBarTitleDisplayMode(.inline)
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
                BackpackHUDView(collectedCount: 2)
                    .padding()
            }
        }
    }
}
