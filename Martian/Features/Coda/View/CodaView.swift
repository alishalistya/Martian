//
//  CodaView.swift
//  Martian
//
//  Created by Arifa Eva Celinia Candra on 09/08/26.
//

import SwiftUI

/// Entry point for the ending cutscene: robot's happy jump + farewell
/// message, then the rocket lifts off from Mars. Call this once the
/// player has finished repairing the robot.
struct CodaView: View {
    var onFinished: () -> Void = {}

    @State private var viewModel = EndingViewModel()

    var body: some View {
        ZStack {
            switch viewModel.scene {
            case .message:
                RobotFarewellView()

            case .launch, .finished:
                RocketDepartureView()
            }
        }
        .animation(.easeInOut(duration: 0.5), value: viewModel.scene)
        .onAppear {
            viewModel.onFinished = onFinished
            viewModel.start()
        }
    }
}

#Preview {
    CodaView()
}
