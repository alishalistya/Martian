//
//  RobotFarewellView.swift
//  Martian
//
//  Created by Arifa Eva Celinia Candra on 09/08/26.
//

import SwiftUI

/// First beat of the ending: robot does its happy jump loop while the
/// farewell message types out below. Layout mirrors StartScreenView, just
/// swapping the walk-cycle sprite for the jump-cycle sprite.
struct RobotFarewellView: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                Image("02_mars_closeup_background")
                    .resizable()
                    .scaledToFill()
                    .frame(width: w, height: h)
                    .clipped()

                VStack {
                    Spacer()

                    SpriteAnimationView(
                        frameNames: ["ROBOT_JUMP_01", "ROBOT_JUMP_02", "ROBOT_JUMP_03", "ROBOT_JUMP_04"],
                        frameDuration: 0.25,
                        width: 500,
                        height: 500
                    )

                    Spacer()

                    CaptionBanner {
                        TypewriterText(
                            fullText:
                                "Beep! Systems restored! My color sensor is fixed, and I'm ready to explore the universe again! Thanks for helping me repair it! I'll remember to keep it away from those UV rays this time. Goodbye for now... Until we meet again!"
                        )
                    }
                }
                .frame(width: w, height: h)
            }
        }
        .ignoresSafeArea()
    }
}

#Preview {
    RobotFarewellView()
}
