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
        if hasStarted {
            MissionView()
        } else {
            TitleScreen { hasStarted = true }
        }
    }
}

#Preview {
    ContentView()
}
