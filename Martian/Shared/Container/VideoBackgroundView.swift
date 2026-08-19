//
//  VideoBackgroundView.swift
//  Martian
//
//  A full-bleed video backdrop: one clip once, then another on a loop — or a
//  single clip that reports back when it is over.
//

import AVFoundation
import SwiftUI

struct VideoBackgroundView: UIViewRepresentable {
    let introName: String

    /// nil plays `introName` once and calls `onFinished`.
    var loopName: String?
    var fileExtension: String = "mp4"

    /// The backdrops are silent by design; a story scene is not.
    var isMuted: Bool = true
    /// Fills the screen and crops the overflow: every clip is 4:3, and a bar
    /// down the side of a full-bleed backdrop reads as a bug rather than a frame.
    var videoGravity: AVLayerVideoGravity = .resizeAspectFill
    var onFinished: (() -> Void)?

    func makeUIView(context: Context) -> PlayerView {
        let view = PlayerView()
        view.backgroundColor = .black
        view.playerLayer.player = context.coordinator.player
        view.playerLayer.videoGravity = videoGravity

        context.coordinator.start()
        return view
    }

    // State flows one way: nothing SwiftUI holds drives the player.
    func updateUIView(_ uiView: PlayerView, context: Context) { }

    static func dismantleUIView(_ uiView: PlayerView, coordinator: Coordinator) {
        coordinator.stop()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(
            intro: url(named: introName),
            loop: loopName.flatMap(url(named:)),
            isMuted: isMuted,
            onFinished: onFinished
        )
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
        private let onFinished: (() -> Void)?

        /// Where the looping part starts, so the timeline can rewind to it.
        private var loopStart: CMTime = .zero
        private var observers: [NSObjectProtocol] = []

        /// A track's asset is held weakly, and splicing a track whose asset has
        /// gone fails with an unhelpful -11800. These keep the sources alive.
        private var sources: [AVAsset] = []

        /// Roughly how long the built timeline runs before it has to rewind.
        private static let timelineLength: TimeInterval = 30 * 60

        init(intro: URL?, loop: URL?, isMuted: Bool, onFinished: (() -> Void)?) {
            self.intro = intro
            self.loop = loop
            self.onFinished = onFinished

            player.isMuted = isMuted
            player.actionAtItemEnd = .pause
        }

        // Splices every clip into one item, so playback never swaps items —
        // an item swap is what leaves the layer with nothing to draw.
        func start() {
            observe(UIApplication.didBecomeActiveNotification, from: nil) { [weak self] in
                self?.player.play()
            }

            Task {
                guard let timeline = await buildTimeline() else {
                    // Nothing to play; don't strand a caller waiting on the end.
                    onFinished?()
                    return
                }

                let item = AVPlayerItem(asset: timeline)
                observe(AVPlayerItem.didPlayToEndTimeNotification, from: item) { [weak self] in
                    self?.handleEnd()
                }

                player.replaceCurrentItem(with: item)
                player.play()
            }
        }

        func stop() {
            player.pause()
            // The item goes with the view: left on the player, a half-hour
            // composition and its decode buffers stay resident behind the
            // screen that has already been replaced.
            player.replaceCurrentItem(with: nil)
            observers.forEach(NotificationCenter.default.removeObserver)
            observers = []
            sources = []
        }

        /// The intro, then the loop repeated enough times to outlast the screen.
        private func buildTimeline() async -> AVAsset? {
            let composition = AVMutableComposition()
            var cursor = CMTime.zero

            if let intro, let clip = await clip(at: intro) {
                cursor = append(clip, to: composition, at: cursor)
            }
            loopStart = cursor

            guard let loop, let clip = await clip(at: loop) else {
                return cursor > .zero ? composition : nil
            }

            let seconds = max(clip.range.duration.seconds, 0.1)
            for _ in 0..<max(Int(Self.timelineLength / seconds), 1) {
                cursor = append(clip, to: composition, at: cursor)
            }

            return composition
        }

        /// A clip that ends and has nowhere to loop back to is simply over.
        private func handleEnd() {
            guard loop != nil else {
                onFinished?()
                return
            }
            // Back to the first loop rather than the very beginning — the intro plays once.
            player.seek(to: loopStart, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
                MainActor.assumeIsolated { self?.player.play() }
            }
        }

        private func append(_ clip: Clip, to composition: AVMutableComposition, at start: CMTime) -> CMTime {
            let video = composition.tracks(withMediaType: .video).first
                ?? composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)
            try? video?.insertTimeRange(clip.range, of: clip.video, at: start)
            video?.preferredTransform = clip.transform

            if let sourceAudio = clip.audio {
                let audio = composition.tracks(withMediaType: .audio).first
                    ?? composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
                try? audio?.insertTimeRange(clip.range, of: sourceAudio, at: start)
            }

            return composition.duration
        }

        private struct Clip {
            let range: CMTimeRange
            let video: AVAssetTrack
            let audio: AVAssetTrack?
            let transform: CGAffineTransform
        }

        private func clip(at url: URL) async -> Clip? {
            let asset = AVURLAsset(url: url)
            sources.append(asset)

            guard let video = try? await asset.loadTracks(withMediaType: .video).first,
                  let duration = try? await asset.load(.duration),
                  let transform = try? await video.load(.preferredTransform)
            else { return nil }

            let audio = try? await asset.loadTracks(withMediaType: .audio).first
            return Clip(
                range: CMTimeRange(start: .zero, duration: duration),
                video: video,
                audio: audio,
                transform: transform
            )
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
