//
//  HowItWorksView.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import SwiftUI

struct HowItWorksView: View {
    @StateObject private var viewModel = ColorSensorViewModel()
    @State private var zoom: CGFloat = 1.0
    @State private var baseZoom: CGFloat = 1.0

    private var shown: RGBReading {
        viewModel.state == .aiming ? viewModel.liveRGB : viewModel.lockedRGB
    }

    private var stepText: String {
        switch viewModel.explainStep {
        case 1: return "1. Sensor memancarkan cahaya ke permukaan."
        case 2: return "2. Cahaya kena satu titik."
        case 3: return "3. Cahaya memantul kembali ke sensor."
        case 4: return "4. Pantulannya berubah jadi angka kontinu."
        default: return "Tap ▶ untuk lihat cara kerja sensor."
        }
    }

    var body: some View {
        ZStack {
            ColorSensorARViewContainer(viewModel: viewModel)
                .ignoresSafeArea()
                .scaleEffect(zoom)
                .ignoresSafeArea()
                .clipped()
                .gesture(
                    MagnifyGesture()
                        .onChanged { value in
                            zoom = min(max(baseZoom * value.magnification, 1.0), 4.0)
                        }
                        .onEnded { _ in baseZoom = zoom }
                )

            VStack {
                HStack {
                    Spacer()
                    if zoom > 1.01 {
                        Button("\(zoom, specifier: "%.1f")× ✕") {
                            zoom = 1.0; baseZoom = 1.0
                        }
                        .font(.caption.bold())
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(.black.opacity(0.6), in: Capsule())
                        .foregroundStyle(.white)
                    }
                }
                Spacer()
            }
            .padding()

            VStack {
                Spacer()

                if viewModel.state == .explaining {
                    explainPanel
                } else {
                    aimingPanel
                }
            }
            .padding(.bottom, 50)
        }
    }

    // Panel pas aiming / surfaceLocked
    private var aimingPanel: some View {
        VStack(spacing: 12) {
            HStack(spacing: 16) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        Color(
                            red: Double(shown.r) / 255,
                            green: Double(shown.g) / 255,
                            blue: Double(shown.b) / 255
                        )
                    )
                    .frame(width: 44, height: 44)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(.white, lineWidth: 1)
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text("Red: \(shown.r)").foregroundStyle(.red)
                    Text("Green: \(shown.g)").foregroundStyle(.green)
                    Text("Blue: \(shown.b)").foregroundStyle(.blue)
                }.font(.headline.monospaced())
            }
            .padding(.horizontal, 20).padding(.vertical, 12)
            .background(.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 12))

            if viewModel.state == .aiming {
                actionButton("Lock Surface", .blue) { viewModel.lockSurface() }
            } else {
                HStack(spacing: 12) {
                    actionButton("How it works ▶", .green) {
                        viewModel.enterExplain()
                    }
                    actionButton("Reset", .orange) { viewModel.reset() }
                }
            }
        }
    }

    // Panel pas explaining
    private var explainPanel: some View {
        VStack(spacing: 14) {
            Text(stepText)
                .font(.callout.bold()).foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 18).padding(.vertical, 12)
                .background(.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 12))

            // Angka muncul di step 4
            if viewModel.explainStep >= 4 {
                Text("→ (R:\(shown.r)  G:\(shown.g)  B:\(shown.b))")
                    .font(.title3.monospaced().bold()).foregroundStyle(.white)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(.blue.opacity(0.7), in: Capsule())
            }

            HStack(spacing: 24) {
                Button { viewModel.prevStep() } label: {
                    Image(systemName: "chevron.left.circle.fill")
                        .font(.system(size: 48))
                }.disabled(viewModel.explainStep == 0)

                Text("\(viewModel.explainStep)/4")
                    .font(.headline)
                    .foregroundStyle(.white)

                Button { viewModel.nextStep() } label: {
                    Image(systemName: "chevron.right.circle.fill")
                        .font(.system(size: 48))
                }.disabled(viewModel.explainStep == 4)
            }
            .foregroundStyle(.white)

            actionButton("Reset", .orange) { viewModel.reset() }
        }
    }

    private func actionButton(_ title: String, _ color: Color, _ action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(.headline.bold())
            .padding(.horizontal, 28).padding(.vertical, 12)
            .background(color, in: Capsule())
            .foregroundStyle(.white)
    }
}

#Preview {
    HowItWorksView()
}
