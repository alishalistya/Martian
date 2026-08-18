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
                MissionView(onFinished: { hasStarted = false })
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
