//
//  AssemblyOverlay.swift
//  Martian
//
//  Mission phase 3: assemble collected parts onto the placed robot.
//  Placeholder — wired into MissionView, but has no UI yet.
//

import SwiftUI

struct AssemblyOverlay: View {
    let onContinue: () -> Void

    var body: some View {
        PhasePlaceholder(title: "Assembly", onContinue: onContinue)
    }
}
