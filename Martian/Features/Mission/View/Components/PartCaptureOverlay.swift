//
//  PartCaptureOverlay.swift
//  Martian
//
//  Assembly stage `capturingPart`: line the real part up with its outline.
//

import SwiftUI

struct PartCaptureOverlay: View {
    let kind: PartKind
    let reading: PartCaptureReading
    let onCancel: () -> Void

    @Environment(\.layoutScale) private var scale
    @Environment(\.viewportSize) private var viewport

    private var frameSize: CGFloat { PartConfig.captureFrameSize(in: viewport) }

    // How far the outline art sits in from the match frame. Shrink it to draw the
    // outline larger; the frame the capture is judged against does not move.
    private let outlineInset: CGFloat = 0

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.xl) {
            Spacer()

            captureFrame

            Spacer()

            InstructionBanner(text: guidance, isReady: reading.isAligned)

            CapsuleActionButton(title: "Not this one", systemImage: "xmark", action: onCancel)
                .padding(.bottom, DesignTokens.Spacing.xxxl)
        }
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: reading.isAligned)
        .transition(.opacity)
    }

    // The outline, with the dwell filling its border as the match holds.
    private var captureFrame: some View {
        ZStack {
            RoundedRectangle(cornerRadius: DesignTokens.CornerRadius.medium)
                .trim(from: 0, to: CGFloat(reading.progress))
                .stroke(
                    DesignTokens.ColorToken.readyStatus,
                    style: StrokeStyle(lineWidth: DesignTokens.Stroke.emphasized * 2, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))

            // The same dashed art the toolbox slot shows, so the outline the user
            // is filling is the one they saw waiting for this part.
            Image(kind.outlineImageName)
                .resizable()
                .scaledToFit()
                .padding(scale(outlineInset))
        }
        .frame(width: frameSize, height: frameSize)
        .accessibilityHidden(true)
    }

    // One thing to fix at a time, in the order it gets in the way.
    private var guidance: String {
        guard reading.isOnScreen else { return "Point the camera at the \(kind.displayName.lowercased())." }
        guard reading.isCloseEnough else { return "Step closer to the \(kind.displayName.lowercased())." }

        if reading.fillRatio > PartConfig.captureFillRange.upperBound { return "Back up a little." }
        if reading.fillRatio < PartConfig.captureFillRange.lowerBound { return "Closer — fill the outline." }
        if reading.centerOffset > PartConfig.captureCenterTolerance(in: viewport) { return "Line it up with the outline." }

        return "Hold steady…"
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        PartCaptureOverlay(
            kind: .rangkaColor,
            reading: PartCaptureReading(
                isTracking: true,
                isOnScreen: true,
                isCloseEnough: true,
                isAligned: true,
                fillRatio: 0.9,
                centerOffset: 20,
                progress: 0.6
            ),
            onCancel: {}
        )
    }
    .measureViewport()
}
