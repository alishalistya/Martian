//
//  VideoBackgroundView.swift
//  Martian
//
//  A full-bleed video backdrop: one clip once, then another on a loop.
//

import AVFoundation
import SwiftUI

struct VideoBackgroundView: UIViewRepresentable {
    let introName: String
    let loopName: String
    var fileExtension: String = "mp4"

    func makeUIView(context: Context) -> PlayerView {
        let view = PlayerView()
        view.backgroundColor = .black
        view.playerLayer.player = context.coordinator.player
        view.playerLayer.videoGravity = .resizeAspectFill

        context.coordinator.start()
        return view
    }

    // State flows one way: nothing SwiftUI holds drives the player.
    func updateUIView(_ uiView: PlayerView, context: Context) { }

    static func dismantleUIView(_ uiView: PlayerView, coordinator: Coordinator) {
        coordinator.stop()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(intro: url(named: introName), loop: url(named: loopName))
    }

    private func url(named name: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: fileExtension)
    }

    /// A view backed by the player's own layer, so the video resizes with it.
    final class PlayerView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }

        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }

    @MainActor
    final class Coordinator {
        let player = AVPlayer()

        private let intro: URL?
        private let loop: URL?

        /// Where the looping part starts, so the timeline can rewind to it.
        private var loopStart: CMTime = .zero
        private var observers: [NSObjectProtocol] = []

        /// A track's asset is held weakly, and splicing a track whose asset has
        /// gone fails with an unhelpful -11800. These keep the sources alive.
        private var sources: [AVAsset] = []

        /// Roughly how long the built timeline runs before it has to rewind.
        private static let timelineLength: TimeInterval = 30 * 60

        init(intro: URL?, loop: URL?) {
            self.intro = intro
            self.loop = loop

            player.isMuted = true
            player.actionAtItemEnd = .pause
        }

        // Splices both clips into one item, so playback never swaps items —
        // an item swap is what leaves the layer with nothing to draw.
        func start() {
            observe(UIApplication.didBecomeActiveNotification, from: nil) { [weak self] in
                self?.player.play()
            }

            Task {
                guard let timeline = await buildTimeline() else { return }

                let item = AVPlayerItem(asset: timeline)
                observe(AVPlayerItem.didPlayToEndTimeNotification, from: item) { [weak self] in
                    self?.rewindToLoop()
                }

                player.replaceCurrentItem(with: item)
                player.play()
            }
        }

        func stop() {
            player.pause()
            observers.forEach(NotificationCenter.default.removeObserver)
            observers = []
        }

        /// The intro, then the loop repeated enough times to outlast the screen.
        private func buildTimeline() async -> AVAsset? {
            let composition = AVMutableComposition()
            guard let track = composition.addMutableTrack(
                withMediaType: .video,
                preferredTrackID: kCMPersistentTrackID_Invalid
            ) else { return nil }

            if let intro, let source = await videoTrack(at: intro) {
                try? track.insertTimeRange(source.range, of: source.track, at: .zero)
                track.preferredTransform = source.transform
            }
            loopStart = composition.duration

            guard let loop, let source = await videoTrack(at: loop) else {
                return composition.duration > .zero ? composition : nil
            }
            if loopStart == .zero {
                track.preferredTransform = source.transform
            }

            let seconds = max(source.range.duration.seconds, 0.1)
            for _ in 0..<Int(Self.timelineLength / seconds) {
                try? track.insertTimeRange(source.range, of: source.track, at: composition.duration)
            }

            return composition
        }

        /// Back to the first loop rather than the very beginning — the intro plays once.
        private func rewindToLoop() {
            player.seek(to: loopStart, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
                MainActor.assumeIsolated { self?.player.play() }
            }
        }

        private func videoTrack(
            at url: URL
        ) async -> (track: AVAssetTrack, range: CMTimeRange, transform: CGAffineTransform)? {
            let asset = AVURLAsset(url: url)
            sources.append(asset)

            guard let track = try? await asset.loadTracks(withMediaType: .video).first,
                  let duration = try? await asset.load(.duration),
                  let transform = try? await track.load(.preferredTransform)
            else { return nil }

            return (track, CMTimeRange(start: .zero, duration: duration), transform)
        }

        private func observe(
            _ name: Notification.Name,
            from object: Any?,
            _ handler: @escaping @MainActor () -> Void
        ) {
            let observer = NotificationCenter.default.addObserver(
                forName: name,
                object: object,
                queue: .main
            ) { _ in
                MainActor.assumeIsolated(handler)
            }
            observers.append(observer)
        }
    }
}
