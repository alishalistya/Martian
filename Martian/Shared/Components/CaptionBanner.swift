//
//  CaptionBanner.swift
//  Martian
//
//  Created by Arifa Eva Celinia Candra on 08/08/26.
//

import SwiftUI

struct CaptionBanner<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("SYSTEM")
                .font(
                    .system(
                        size: 13,
                        weight: .bold,
                        design: .monospaced
                    )
                )
                .foregroundColor(.white.opacity(0.5))

            content()
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .padding(.horizontal, 28)
        .padding(.vertical, 18)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(
                    Color(
                        red: 0.12,
                        green: 0.13,
                        blue: 0.14
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(
                    Color.white.opacity(0.12),
                    lineWidth: 1
                )
        )
        .shadow(
            color: .black.opacity(0.35),
            radius: 10,
            x: 0,
            y: 4
        )
        .padding(.horizontal, 32)
        .padding(.bottom, 24)
    }
}

struct TypewriterText: View {
    let fullText: String

    @State private var visibleCount = 0

    var body: some View {
        Text(String(fullText.prefix(visibleCount)))
            .font(
                .system(
                    size: 18,
                    weight: .medium,
                    design: .monospaced
                )
            )
            .foregroundColor(.white.opacity(0.9))
            .multilineTextAlignment(.leading)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .onAppear {
                animateTyping()
            }
    }

    private func animateTyping() {
        visibleCount = 0

        for i in 0...fullText.count {
            DispatchQueue.main.asyncAfter(
                deadline: .now() + Double(i) * 0.035
            ) {
                visibleCount = i
            }
        }
    }
}

#Preview {
    ZStack {
        Color.black
            .ignoresSafeArea()

        VStack {
            Spacer()

            CaptionBanner {
                TypewriterText(
                    fullText:
                        "BEEP... BOOP...\n" +
                        "SYSTEM REBOOTING...\n" +
                        "SOMETHING FEELS OFF."
                )
            }
        }
    }
}
