//
//  SpaceFlightView.swift
//  Martian
//
//  Created by Arifa Eva Celinia Candra on 08/08/26.
//

import SwiftUI

struct SpaceFlightView: View {
    /// true once the collision has happened, so the parent can advance the scene
    var isImpact: Bool

    @State private var rocketProgress: CGFloat = 0
    @State private var asteroidProgress: CGFloat = 0
    @State private var showBurst = false
    @State private var shakeOffset: CGSize = .zero

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            // Rocket travels from the left-middle toward the center.
            let rocketX = w * 0.10 + (w * 0.35) * rocketProgress
            let rocketY = h * 0.35 + (h * 0.05) * rocketProgress

            // Asteroid comes from the upper-right and moves toward the same point.
            let asteroidX = w * 1.1 - (w * 0.55) * asteroidProgress
            let asteroidY = h * 0.20 + (h * 0.15) * asteroidProgress

            ZStack {
                // MARK: - Background

                Image("13_space_sun_background")
                    .resizable()
                    .scaledToFill()
                    .frame(width: w, height: h)
                    .clipped()

                // MARK: - Rocket Flame

                Image("06_rocket_flame")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 90, height: 90)
                    .rotationEffect(.degrees(20))
                    .position(
                        x: rocketX - 34,
                        y: rocketY + 22
                    )
                    .opacity(isImpact ? 0 : 1)

                // MARK: - Rocket

                Image("05_rocket")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 180, height: 180)
//                    .rotationEffect(.degrees(-0.5))
                    .position(
                        x: rocketX,
                        y: rocketY
                    )
                    .opacity(isImpact ? 0 : 1)

                // MARK: - Asteroid

                Image("07_big_asteroid")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 300, height: 300)
                    .position(
                        x: asteroidX,
                        y: asteroidY
                    )
                    .opacity(isImpact ? 0 : 1)

                // MARK: - Impact Burst

                if showBurst {
                    Image("09_impact_burst")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 800, height: 800)
                        .position(
                            x: rocketX,
                            y: rocketY
                        )
                        .transition(
                            .scale(scale: 0.3)
                            .combined(with: .opacity)
                        )
                }
            }
            .offset(shakeOffset)
            .onAppear {
                withAnimation(.easeIn(duration: 2.4)) {
                    rocketProgress = 1
                    asteroidProgress = 1
                }
            }
            .onChange(of: isImpact) { _, newValue in
                guard newValue else { return }

                triggerImpact()
            }
        }
        .ignoresSafeArea()
    }

    private func triggerImpact() {
        withAnimation(.easeOut(duration: 0.15)) {
            showBurst = true
        }

        // Quick screen shake
        let shakes: [CGSize] = [
            CGSize(width: -10, height: 4),
            CGSize(width: 12, height: -6),
            CGSize(width: -8, height: -3),
            CGSize(width: 6, height: 5),
            CGSize(width: 0, height: 0)
        ]

        for (i, shake) in shakes.enumerated() {
            DispatchQueue.main.asyncAfter(
                deadline: .now() + Double(i) * 0.06
            ) {
                withAnimation(.easeInOut(duration: 0.06)) {
                    shakeOffset = shake
                }
            }
        }
    }
}

#Preview {
    SpaceFlightView(isImpact: false)
}
