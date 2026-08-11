//
//  MartianApp.swift
//  Martian
//
//  Created by Shem Josh Lowell on 31/07/26.
//

import SwiftUI

@main
struct MartianApp: App {
    init() {
        ARECSRegistry.registerAll()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
