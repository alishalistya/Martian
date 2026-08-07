//
//  ContentView.swift
//  Martian
//
//  Created by Shem Josh Lowell on 31/07/26.
//

import SwiftUI
import RealityKit

struct ContentView: View {
    @StateObject private var viewModel = ARSceneViewModel()

    var body: some View {
        ZStack(alignment: .bottom) {
            ARViewContainer(viewModel: viewModel)
                .edgesIgnoringSafeArea(.all)

            if !viewModel.isRobotSpawned {
                Button("Spawn Robot") {
                    viewModel.spawnRobot()
                }
                .padding()
                .background(.white)
                .clipShape(Capsule())
                .padding(.bottom, 40)
            }
        }
    }
}
