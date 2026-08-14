//
//  RGBValueOverlay.swift
//  Martian
//

import SwiftUI

struct RGBValueOverlay: View {
    let reading: RGBReading
    var accent: Color = Color(red: 0.42, green: 0.86, blue: 0.55)
    var cardColor: Color = Color(red: 0.2, green: 0.2, blue: 0.22).opacity(0.55)

    private var swatch: Color {
        Color(red: Double(reading.r) / 255,
              green: Double(reading.g) / 255,
              blue: Double(reading.b) / 255)
    }

    var body: some View {
        VStack(spacing: 18) {
            Text("RGB VALUE")
                .font(.system(.title, design: .monospaced).bold())
                .foregroundStyle(accent)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 28)
                .padding(.vertical, 12)
                .overlay(Capsule().stroke(accent, lineWidth: 1.5))

            VStack(spacing: 4) {
                channelRow("R", value: reading.r, tint: .red)
                channelRow("G", value: reading.g, tint: .green)
                channelRow("B", value: reading.b, tint: .blue)
            }
            .fixedSize(horizontal: true, vertical: false)

            RoundedRectangle(cornerRadius: 6)
                .fill(swatch)
                .frame(height: 96)
                .padding(.horizontal, 24)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 22)
        .frame(maxWidth: 340)
        .background(RoundedRectangle(cornerRadius: 24).fill(cardColor))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(accent, lineWidth: 1.5))
    }

    private func channelRow(_ label: String, value: Int, tint: Color) -> some View {
        HStack(spacing: 14) {
            (Text(label).foregroundStyle(tint) + Text(":").foregroundStyle(.white))
                .frame(width: 90, alignment: .trailing)

            Text("\(percent(of: value))%")
                .foregroundStyle(.white)
                .monospacedDigit()
                .frame(width: 120, alignment: .leading)
        }
        .font(.system(size: 40, weight: .bold, design: .monospaced))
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
}
