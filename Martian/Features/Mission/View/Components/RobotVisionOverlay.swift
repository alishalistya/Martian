//
//  RobotVisionOverlay.swift
//  Martian
//
//  The visor framing the world as the robot sees it, colour drained away.
//

import SwiftUI

struct RobotVisionOverlay: View {
    let line: String?
    let onBack: () -> Void

    @Environment(\.layoutScale) private var scale

    // One-offs traced from the Figma frame; nothing else in the app uses them.
    private static let surround = Color(hex: 0x15141C)
    private static let bezelInner = Color(hex: 0x595961)
    private static let bezelRim = Color(hex: 0x13131A)
    private static let hardware = Color(hex: 0x9B9B9B)
    private static let hardwarePlate = Color(hex: 0x6C6C72)

    var body: some View {
        ZStack {
            visor

            // Deliberately outside the artwork's layer: the visor may bleed under
            // the Dynamic Island, but the button that leaves it may not.
            PillButton(title: "Back", action: onBack)
                .accessibilityHint("Returns to your own view of the room.")
                .padding(.leading, scale(16))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)

            remark
        }
        .transition(.opacity)
    }

    // The robot talking about what it can make out, in the same card it uses
    // everywhere else — portrait included.
    @ViewBuilder
    private var remark: some View {
        if let line {
            DialogueBox(text: line)
                .padding(.horizontal, scale(DesignTokens.Spacing.xxxl))
                .padding(.bottom, scale(DesignTokens.Spacing.xxxl))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .transition(.opacity)
        }
    }

    private var visor: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            // The visor's opening, inset from the window on every side.
            let opening = CGRect(x: w * 0.066, y: h * 0.11, width: w * 0.868, height: h * 0.78)
            let radius = min(opening.width, opening.height) * 0.32
            let bezel = min(w * 0.036, h * 0.086)

            ZStack {
                surroundMask(in: geo.size, opening: opening, radius: radius)
                bezelRing(opening: opening, radius: radius, thickness: bezel)
                hardwareNotch(opening: opening, thickness: bezel)
                hardwareDots(opening: opening, thickness: bezel)
                brackets(in: geo.size)
            }
        }
        .ignoresSafeArea()
    }

    // Everything outside the opening, so the camera only shows through the visor.
    private func surroundMask(in size: CGSize, opening: CGRect, radius: CGFloat) -> some View {
        Path { path in
            path.addRect(CGRect(origin: .zero, size: size))
            path.addRoundedRect(in: opening, cornerSize: CGSize(width: radius, height: radius))
        }
        .fill(Self.surround, style: FillStyle(eoFill: true))
    }

    private func bezelRing(opening: CGRect, radius: CGFloat, thickness: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)

        return shape
            .stroke(
                LinearGradient(
                    colors: [Palette.backgroundSurface, Self.bezelInner],
                    startPoint: .top,
                    endPoint: .center
                ),
                lineWidth: thickness
            )
            .overlay(
                shape.stroke(Self.bezelRim, lineWidth: scale.stroke(3))
            )
            .frame(width: opening.width, height: opening.height)
            .position(x: opening.midX, y: opening.midY)
    }

    // The sensor strip set into the top of the bezel.
    private func hardwareNotch(opening: CGRect, thickness: CGFloat) -> some View {
        Capsule()
            .fill(Self.hardware)
            .frame(width: opening.width * 0.11, height: thickness * 0.28)
            .position(x: opening.midX, y: opening.minY - thickness * 0.32)
    }

    // The three lit indicators set into the bottom of the bezel.
    private func hardwareDots(opening: CGRect, thickness: CGFloat) -> some View {
        let dot = thickness * 0.2

        return HStack(spacing: dot * 0.9) {
            ForEach(0 ..< 3, id: \.self) { _ in
                Circle()
                    .fill(.white)
                    .frame(width: dot, height: dot)
                    .shadow(color: .white.opacity(0.8), radius: dot * 0.5)
            }
        }
        .padding(.horizontal, dot)
        .padding(.vertical, dot * 0.5)
        .background(Self.hardwarePlate, in: RoundedRectangle(cornerRadius: dot * 0.7, style: .continuous))
        .position(x: opening.midX, y: opening.maxY + thickness * 0.18)
    }

    // The viewfinder framing what the sensor is reading.
    private func brackets(in size: CGSize) -> some View {
        RoundedRectangle(cornerRadius: scale(40), style: .continuous)
            .trim(from: 0, to: 1)
            .stroke(Palette.accentDefault, style: StrokeStyle(lineWidth: scale.stroke(3), lineCap: .round))
            .mask(alignment: .center) {
                // Only the left and right sides of the frame are drawn.
                HStack(spacing: 0) {
                    Color.black.frame(width: size.width * 0.06)
                    Spacer(minLength: 0)
                    Color.black.frame(width: size.width * 0.06)
                }
            }
            .frame(width: size.width * 0.68, height: size.height * 0.43)
            .position(x: size.width / 2, y: size.height / 2)
    }

}

#Preview {
    ZStack {
        Color(white: 0.35).ignoresSafeArea()
        RobotVisionOverlay(line: RobotVisionScript.baseWired, onBack: {})
    }
    .measureViewport()
}
