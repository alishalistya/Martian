//
//  SpriteAnimationView.swift
//  Martian
//
//  Created by Arifa Eva Celinia Candra on 08/08/26.
//

import SwiftUI
import Combine

/// Loops through a list of image asset names to fake a simple sprite
/// animation (walk cycle, jump cycle, etc). Reusable anywhere you'd
/// otherwise hardcode a single Image(...).
struct SpriteAnimationView: View {
    let frameNames: [String]
    var frameDuration: Double = 0.3
    var width: CGFloat = 90
    var height: CGFloat = 90

    @State private var currentFrame = 0

    private let timer: Publishers.Autoconnect<Timer.TimerPublisher>

    init(frameNames: [String], frameDuration: Double = 0.3, width: CGFloat = 90, height: CGFloat = 90) {
        self.frameNames = frameNames
        self.frameDuration = frameDuration
        self.width = width
        self.height = height
        self.timer = Timer.publish(every: frameDuration, on: .main, in: .common).autoconnect()
    }

    var body: some View {
        Group {
            if frameNames.isEmpty {
                Color.clear
            } else {
                Image(frameNames[currentFrame % frameNames.count])
                    .resizable()
                    .scaledToFit()
            }
        }
        .frame(width: width, height: height)
        .onReceive(timer) { _ in
            guard !frameNames.isEmpty else { return }
            currentFrame = (currentFrame + 1) % frameNames.count
        }
    }
}

#Preview {
    SpriteAnimationView(
        frameNames: ["ROBOT_WALK_01", "ROBOT_WALK_02", "ROBOT_WALK_03", "ROBOT_WALK_04"],
        width: 500,
        height: 500
    )
}
