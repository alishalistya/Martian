//
//  StartScreenView.swift
//  Martian
//
//  Created by Arifa Eva Celinia Candra on 08/08/26.
//

import SwiftUI

struct StartScreenView: View {
    var onPlay: () -> Void

    @State private var pulse = false

    var body: some View {
        ZStack {
            Image("02_mars_closeup_background")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Text("Martian")
                    .font(.system(size: 96, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)

                SpriteAnimationView(
                    frameNames: ["ROBOT_WALK_01", "ROBOT_WALK_02", "ROBOT_WALK_03",
                        "ROBOT_WALK_04"],
                    frameDuration: 0.25,
                    width: 500,
                    height: 500
                )

                Button(action: onPlay) {
                    Image(systemName: "play.circle.fill")
                        .resizable()
                        .frame(width: 84, height: 84)
                        .foregroundColor(.white)
                        .scaleEffect(pulse ? 1.06 : 1.0)
                }
                .buttonStyle(.plain)
                .onAppear {
                    withAnimation(
                        .easeInOut(duration: 1.1)
                            .repeatForever(autoreverses: true)
                    ) {
                        pulse = true
                    }
                }
            }
        }
    }
}

#Preview {
    StartScreenView(onPlay: {})
}
