//
//  RGBValueOverlay.swift
//  Martian
//

import SwiftUI

struct RGBValueOverlay: View {
    let reading: RGBReading
    var accent: Color = Palette.accentDefault
    var cardColor: Color = Palette.backgroundOverlay

    @Environment(\.layoutScale) private var scale

    private var swatch: Color {
        Color(red: Double(reading.r) / 255,
              green: Double(reading.g) / 255,
              blue: Double(reading.b) / 255)
    }

    var body: some View {
        VStack(spacing: scale(18)) {
            Text("RGB VALUE")
                .font(Typography.caption(scale))
                .foregroundStyle(accent)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, scale(28))
                .padding(.vertical, scale(12))
                .overlay(Capsule().stroke(accent, lineWidth: scale.stroke(1.5)))

            VStack(spacing: scale(4)) {
                channelRow("R", value: reading.r, tint: .red)
                channelRow("G", value: reading.g, tint: .green)
                channelRow("B", value: reading.b, tint: .blue)
            }
            .fixedSize(horizontal: true, vertical: false)

            RoundedRectangle(cornerRadius: scale(6))
                .fill(swatch)
                .frame(height: scale(96))
                .padding(.horizontal, scale(24))
        }
        .padding(.horizontal, scale(24))
        .padding(.vertical, scale(22))
        .frame(maxWidth: scale(340))
        .background(RoundedRectangle(cornerRadius: scale(24)).fill(cardColor))
        .overlay(RoundedRectangle(cornerRadius: scale(24)).stroke(accent, lineWidth: scale.stroke(1.5)))
    }

    private func channelRow(_ label: String, value: Int, tint: Color) -> some View {
        HStack(spacing: scale(14)) {
            (Text(label).foregroundStyle(tint) + Text(":").foregroundStyle(.white))
                .frame(width: scale(90), alignment: .trailing)

            Text("\(percent(of: value))%")
                .foregroundStyle(.white)
                .monospacedDigit()
                .frame(width: scale(120), alignment: .leading)
        }
        .font(Typography.caption(scale))
        .lineLimit(1)
        .minimumScaleFactor(0.5)
    }

    private func percent(of value: Int) -> Int {
        Int((Double(value) / 255 * 100).rounded())
    }
}

#Preview {
    RGBValueOverlay(reading: RGBReading(r: 153, g: 77, b: 138))
        .padding(40)
        .background(Color(white: 0.25))
        .measureViewport()
}
