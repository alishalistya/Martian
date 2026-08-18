//
//  LoopingSound.swift
//  Martian
//
//  Background music that lasts exactly as long as the view asking for it.
//

import AVFoundation
import SwiftUI

@MainActor
final class LoopingSoundPlayer {
    private var player: AVAudioPlayer?
    private var observer: NSObjectProtocol?

    func start(_ name: String, fileExtension: String, volume: Float) {
        guard player == nil,
              let url = Bundle.main.url(forResource: name, withExtension: fileExtension),
              let player = try? AVAudioPlayer(contentsOf: url)
        else { return }

        // Music is the point of the title screen, so it plays past the silent switch.
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback)
        try? session.setActive(true)

        player.numberOfLoops = -1 // forever
        player.volume = volume
        player.prepareToPlay()
        player.play()
        self.player = player

        // Audio is interrupted while the app is away and does not resume itself.
        observer = NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { _ in
            MainActor.assumeIsolated { _ = player.play() }
        }
    }

    /// Fades out rather than cutting, then lets the session go.
    func stop(fadeDuration: TimeInterval) {
        guard let player else { return }
        self.player = nil

        if let observer {
            NotificationCenter.default.removeObserver(observer)
            self.observer = nil
        }

        player.setVolume(0, fadeDuration: fadeDuration)
        Task {
            try? await Task.sleep(for: .seconds(fadeDuration))
            player.stop()
            // The session is deliberately left active: the story scene's own
            // audio starts while this is still fading, and tearing the session
            // down under it is a race with nothing to gain.
        }
    }
}

private struct LoopingSoundModifier: ViewModifier {
    let name: String
    let fileExtension: String
    let volume: Float
    let fadeOut: TimeInterval

    @State private var player = LoopingSoundPlayer()

    func body(content: Content) -> some View {
        content
            .onAppear { player.start(name, fileExtension: fileExtension, volume: volume) }
            .onDisappear { player.stop(fadeDuration: fadeOut) }
    }
}

extension View {

    /// Loops a bundled sound for as long as this view is on screen.
    func loopingSound(
        _ name: String,
        fileExtension: String = "wav",
        volume: Float = 1,
        fadeOut: TimeInterval = 0.6
    ) -> some View {
        modifier(
            LoopingSoundModifier(
                name: name,
                fileExtension: fileExtension,
                volume: volume,
                fadeOut: fadeOut
            )
        )
    }
}
