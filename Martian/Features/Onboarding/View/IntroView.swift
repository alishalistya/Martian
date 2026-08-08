//
//  IntroView.swift
//  Martian
//
//  Created by Arifa Eva Celinia Candra on 08/08/26.
//

import SwiftUI

struct IntroView: View {
    @State private var viewModel = IntroViewModel()

    var body: some View {
        ZStack {
            switch viewModel.scene {
            case .start:
                StartScreenView(
                    onPlay: viewModel.startSequence
                )

            case .flying, .impact:
                SpaceFlightView(
                    isImpact: viewModel.isImpact
                )

            case .crashed, .waking, .finished:
                MarsCrashView(
                    isAwake: viewModel.isAwake
                )
            }
        }
        .animation(
            .easeInOut(duration: 0.5),
            value: viewModel.scene
        )
    }
}

#Preview {
    IntroView()
}
