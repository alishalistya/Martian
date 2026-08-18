//
//  TapPromptRipple.swift
//  Martian
//
//  The pulsing marker that sits beside whatever the scene is asking the user to tap.
//

import SwiftUI

struct TapPromptRipple: View {
    var diameter: CGFloat = 150

    @Environment(\.layoutScale) private var scale
    @State private var isPulsing = false

    var body: some View {
        ZStack {
            // The wave that leaves the marker and fades on its way out.
            Circle()
                .stroke(.white.opacity(0.9), lineWidth: scale.stroke(2))
                .frame(width: scale(diameter), height: scale(diameter))
                .scaleEffect(isPulsing ? 1 : 0.45)
                .opacity(isPulsing ? 0 : 1)

            Circle()
                .stroke(.white.opacity(0.85), lineWidth: scale.stroke(2))
                .frame(width: scale(diameter * 0.55), height: scale(diameter * 0.55))

            Circle()
                .fill(.white)
                .frame(width: scale(diameter * 0.09), height: scale(diameter * 0.09))
        }
        .shadow(color: .black.opacity(0.35), radius: scale(4))
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeOut(duration: 1.6).repeatForever(autoreverses: false)) {
                isPulsing = true
            }
        }
    }
}

#Preview {
    ZStack {
        Color(white: 0.35).ignoresSafeArea()
        TapPromptRipple()
    }
    .measureViewport()
}
