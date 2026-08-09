//
//  RocketDepartureView.swift
//  Martian
//
//  Created by Arifa Eva Celinia Candra on 09/08/26.
//

import SwiftUI

/// Second beat of the ending: the (now-repaired) rocket sits on the Mars
/// surface for a moment, then lifts off and flies away into the sky.
struct RocketDepartureView: View {
    @State private var liftoffProgress: CGFloat = 0
    @State private var flameVisible = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            // Rocket starts resting on the ground, then rises and drifts
            // up-and-away toward the top of the screen.
            let rocketX = w * 0.5 + (w * 0.12) * liftoffProgress
            let rocketY = h * 0.68 - (h * 0.85) * liftoffProgress
            let rocketScale = 1.0 - 0.35 * liftoffProgress

            ZStack {
                Image("02_mars_closeup_background")
                    .resizable()
                    .scaledToFill()
                    .frame(width: w, height: h)
                    .clipped()

                if flameVisible {
                    Image("06_rocket_flame")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 90, height: 90)
                        .rotationEffect(.degrees(180))
                        .scaleEffect(rocketScale)
                        .position(x: rocketX, y: rocketY + 58 * rocketScale)
                        .opacity(1 - liftoffProgress * 0.3)
                }

                Image("05_rocket")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 500, height:500)
                    .scaleEffect(rocketScale)
                    .position(x: rocketX, y: rocketY)
            }
            .opacity(liftoffProgress > 0.92 ? 1 - (liftoffProgress - 0.92) / 0.08 : 1)
            .onAppear {
                // Sit on the ground for a beat before igniting.
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    flameVisible = true
                    withAnimation(.easeIn(duration: 2.6)) {
                        liftoffProgress = 1
                    }
                }
            }
        }
        .ignoresSafeArea()
    }
}

#Preview {
    RocketDepartureView()
}
