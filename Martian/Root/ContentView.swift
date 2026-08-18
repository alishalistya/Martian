//
//  ContentView.swift
//  Martian
//
//  Created by Shem Josh Lowell on 31/07/26.
//  App-level router: title screen, then the mission.
//

import SwiftUI

struct ContentView: View {
    @State private var hasStarted = false

    var body: some View {
        Group {
            if hasStarted {
                // A fresh MissionView, so replaying starts from a clean view model.
                MissionView { hasStarted = false }
            } else {
                TitleScreen { hasStarted = true }
            }
        }
        // Measured once here, so nothing below has to size itself against the device.
        .measureViewport()
    }
}

#Preview {
    ContentView()
}
