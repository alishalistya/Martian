//
//  HowItWorksOverlay.swift
//  Martian
//
//  Mission phase 4: explain what the assembled robot does.
//  Placeholder — wired into MissionView, but has no UI yet.
//

import SwiftUI

struct HowItWorksOverlay: View {
    let onContinue: () -> Void

    var body: some View {
        PhasePlaceholder(title: "How It Works", onContinue: onContinue)
    }
}
