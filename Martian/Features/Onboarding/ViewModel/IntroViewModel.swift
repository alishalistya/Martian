//
//  IntroViewModel.swift
//  Martian
//
//  Created by Arifa Eva Celinia Candra on 08/08/26.
//

import SwiftUI
import Observation

@Observable
final class IntroViewModel {
    private(set) var scene: StoryScene = .start

    var onFinished: () -> Void = {}

    var isImpact: Bool {
        scene == .impact
    }

    var isAwake: Bool {
        scene == .waking || scene == .finished
    }

    func startSequence() {
        // 🚀 Start flying
        advance(to: .flying)

        // 💥 Rocket hits asteroid
        after(2.4) {
            self.advance(to: .impact)
        }

        // 🌑 Rocket crashes onto Mars
        after(2.9) {
            self.advance(to: .crashed)
        }

        // 🤖 Robot wakes up AFTER the system message
        after(7.0) {
            self.advance(to: .waking)
        }

        // Finish scene
        after(9.0) {
            self.advance(to: .finished)
            self.onFinished()
        }
    }

    private func advance(to newScene: StoryScene) {
        withAnimation(.easeInOut(duration: 0.5)) {
            scene = newScene
        }
    }

    private func after(
        _ seconds: Double,
        _ action: @escaping () -> Void
    ) {
        DispatchQueue.main.asyncAfter(
            deadline: .now() + seconds,
            execute: action
        )
    }
}
