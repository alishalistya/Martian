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

    @Environment(PartOutlineLibrary.self) private var outlines: PartOutlineLibrary?
    @Environment(\.layoutScale) private var scale
    @Environment(\.viewportSize) private var viewport

    private var frameSize: CGFloat { PartConfig.captureFrameSize(in: viewport) }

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
                .stroke(DesignTokens.ColorToken.hudStroke, lineWidth: DesignTokens.Stroke.hairline)

            RoundedRectangle(cornerRadius: DesignTokens.CornerRadius.medium)
                .trim(from: 0, to: CGFloat(reading.progress))
                .stroke(
                    DesignTokens.ColorToken.readyStatus,
                    style: StrokeStyle(lineWidth: DesignTokens.Stroke.emphasized * 2, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))

            PartSilhouette(contours: outlines?[kind] ?? [])
                .stroke(
                    tint,
                    style: StrokeStyle(
                        lineWidth: DesignTokens.Stroke.emphasized,
                        lineJoin: .round,
                        dash: reading.isAligned ? [] : [6, 5]
                    )
                )
                .padding(scale(DesignTokens.Spacing.xl))
        }
        .frame(width: frameSize, height: frameSize)
        .accessibilityHidden(true)
    }

    private var tint: Color {
        reading.isAligned
            ? DesignTokens.ColorToken.readyStatus
            : DesignTokens.ColorToken.primaryText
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
