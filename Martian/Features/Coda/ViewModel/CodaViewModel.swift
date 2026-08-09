//
//  CodaViewModel.swift
//  Martian
//
//  Created by Arifa Eva Celinia Candra on 09/08/26.
//

import SwiftUI
import Observation

/// Owns the ending cutscene's state machine and timing. Views just read
/// `scene` — no timing/business logic lives in the View layer.
@Observable
final class EndingViewModel {
    private(set) var scene: EndingScene = .message

    /// Called once the whole sequence reaches `.finished`.
    var onFinished: () -> Void = {}

    /// Farewell message typed out on the first screen. Exposed here (not
    /// hardcoded in the View) so the ViewModel can time the transition to
    /// match how long it takes to finish typing.
    let farewellMessage =
        "Beep! Systems restored! My color sensor is fixed, and I'm ready " +
        "to explore the universe again! Thanks for helping me repair it! " +
        "I'll remember to keep it away from those UV rays this time. " +
        "Goodbye for now... Until we meet again!"

    func start() {
        advance(to: .message)

        // Give the typewriter enough time to finish (0.035s / char, see
        // TypewriterText) plus a pause so the player can actually read it.
        let typingDuration = Double(farewellMessage.count) * 0.035
        let readPause = 2.5
        after(typingDuration + readPause) { self.advance(to: .launch) }

        // Rocket sits for a beat, then lifts off (~2.6s animation) — see
        // RocketDepartureView for the actual liftoff timing.
        after(typingDuration + readPause + 1.0 + 2.6) {
            self.advance(to: .finished)
            self.onFinished()
        }
    }

    private func advance(to newScene: EndingScene) {
        withAnimation(.easeInOut(duration: 0.5)) { scene = newScene }
    }

    private func after(_ seconds: Double, _ action: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: action)
    }
}
