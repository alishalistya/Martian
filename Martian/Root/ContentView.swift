//
//  ContentView.swift
//  Martian
//
//  Created by Shem Josh Lowell on 31/07/26.
//

import SwiftUI
import RealityKit

enum DemoScreen: String, CaseIterable, Identifiable {
    case robot = "Robot"
    case howItWorks = "How It Works"

    var id: String { rawValue }
}

struct ContentView: View {
    @State private var selectedDemo: DemoScreen = .robot

    var body: some View {
        ZStack(alignment: .top) {
            switch selectedDemo {
            case .robot:
                RobotDemoView()
            case .howItWorks:
                HowItWorksView()
            }

            Picker("Demo", selection: $selectedDemo) {
                ForEach(DemoScreen.allCases) { demo in
                    Text(demo.rawValue).tag(demo)
                }
            }
            .pickerStyle(.segmented)
            .padding()
            .background(.black.opacity(0.4), in: RoundedRectangle(cornerRadius: 12))
            .padding()
        }
    }
}

private struct RobotDemoView: View {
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

#Preview {
    ContentView()
}
