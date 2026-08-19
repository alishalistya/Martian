//
//  SoundEffect.swift
//  Martian
//
//  One-shot sounds, played over whatever music the phase is running.
//

import AVFoundation
import SwiftUI

/// The app's sound effects, named by what they mark rather than by their file.
enum SoundEffect: String, CaseIterable {
    case buttonTap = "Click Any Button"
    case robotPulse = "Click Robot Pulse"
    case robotSpawn = "Robot Spawn"
    case componentCollected = "Component Collected"
    case componentPlaced = "Put Component"
    case colorSensorLocked = "Color Sensor Locked"

    var volume: Float {
        switch self {
        case .buttonTap: 0.6
        default: 1
        }
    }
}

/// Plays the effects, holding one prepared player per sound.
///
/// A repeat of the same effect restarts its player rather than layering a
/// second one: these mark taps and landings, which never overlap with
/// themselves, and one player per sound keeps them ready to fire.
@MainActor
enum SFX {
    private static var players: [SoundEffect: AVAudioPlayer] = [:]
    private static var hasConfiguredSession = false

    static func play(_ effect: SoundEffect) {
        guard let player = player(for: effect) else { return }

        configureSessionIfNeeded()
        player.currentTime = 0
        player.play()
    }

    private static func player(for effect: SoundEffect) -> AVAudioPlayer? {
        if let cached = players[effect] { return cached }

        guard let url = Bundle.main.url(forResource: effect.rawValue, withExtension: "mp3"),
              let player = try? AVAudioPlayer(contentsOf: url)
        else { return nil }

        player.volume = effect.volume
        player.prepareToPlay()
        players[effect] = player
        return player
    }

    // Same category the music uses: effects play past the silent switch, and
    // asking for it twice is harmless if a track got there first.
    private static func configureSessionIfNeeded() {
        guard !hasConfiguredSession else { return }
        hasConfiguredSession = true

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback)
        try? session.setActive(true)
    }
}

/// Wraps a button's action so every button in the app clicks the same way.
@MainActor
func withButtonTap(_ action: @escaping () -> Void) -> () -> Void {
    {
        SFX.play(.buttonTap)
        action()
    }
}
