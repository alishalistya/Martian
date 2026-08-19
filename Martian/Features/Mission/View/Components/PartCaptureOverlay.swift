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

    private let outlineInset: CGFloat = 0

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.xl) {
            Spacer()

            captureFrame

            Spacer()

            PillButton(
                title: "Not this one",
                style: .secondary,
                action: onCancel
            )
            .padding(.bottom, DesignTokens.Spacing.xxxl)
        }
        .animation(.easeInOut(duration: DesignTokens.Motion.quick), value: reading.isAligned)
        .transition(.opacity)
    }

    private var captureFrame: some View {
        ZStack {
            RoundedRectangle(cornerRadius: DesignTokens.CornerRadius.medium)
                .trim(from: 0, to: CGFloat(reading.progress))
                .stroke(
                    DesignTokens.ColorToken.readyStatus,
                    style: StrokeStyle(lineWidth: DesignTokens.Stroke.emphasized * 2, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            
            Image(kind.outlineImageName)
                .resizable()
                .scaledToFit()
                .padding(scale(outlineInset))
        }
        .frame(width: frameSize, height: frameSize)
        .accessibilityHidden(true)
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
