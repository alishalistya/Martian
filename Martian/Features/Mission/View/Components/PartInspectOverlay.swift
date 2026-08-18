//
//  PartInspectOverlay.swift
//  Martian
//
//  Assembly stage `inspectingPart`: the part the user just found, named and
//  explained, with the hunt held until they have read it.
//

import SwiftUI

struct PartInspectOverlay: View {
    let kind: PartKind
    let onContinue: () -> Void

    @Environment(\.layoutScale) private var scale
    @Environment(\.viewportSize) private var viewport

    // Sized off the capture frame, so the part lands where its outline just was
    // and reads as having turned into the real thing. Tune the multiplier alone —
    // the frame itself is what capture is judged against.
    private let artworkScale: CGFloat = 0.7

    private var artworkSize: CGFloat { PartConfig.captureFrameSize(in: viewport) * artworkScale }

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            Image(kind.collectedImageName)
                .resizable()
                .scaledToFit()
                .frame(width: artworkSize, height: artworkSize)
                .accessibilityHidden(true)

            Spacer()

            DialogueBox(
                text: kind.explanation,
                title: kind.displayName,
                nextTitle: "Continue",
                showsTitle: true,
                showsNextButton: true,
                onNext: onContinue
            )
            .padding(.horizontal, scale(DesignTokens.Spacing.xl))
            .padding(.bottom, scale(DesignTokens.Spacing.xxxl))
        }
        .transition(.opacity)
    }
}

#Preview {
    ZStack {
        Color(white: 0.35).ignoresSafeArea()
        PartInspectOverlay(kind: .photodiode) {}
    }
    .measureViewport()
}
