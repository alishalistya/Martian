//
//  MartianApp.swift
//  Martian
//
//  Created by Shem Josh Lowell on 31/07/26.
//

import SwiftUI
import UIKit

@main
struct MartianApp: App {
    @Environment(\.scenePhase) private var scenePhase

    init() {
        ARECSRegistry.registerAll()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        // Long stretches of the mission are watched, not touched — scanning for a
        // surface, hunting parts — so the screen must not dim out from under it.
        // The system clears this on backgrounding, hence re-arming on every phase.
        .onChange(of: scenePhase, initial: true) { _, phase in
            UIApplication.shared.isIdleTimerDisabled = phase == .active
        }
    }
}
