//
//  MissionModel.swift
//  Martian
//
//  The top-level flow the user moves through. Each case owns a screen overlay;
//  the AR layer underneath them is shared and never torn down between phases.
//

import Foundation

enum MissionPhase: Int, CaseIterable, Comparable {
    case story
    case calibration
    case assembly
    case howItWorks
    case endStory

    // Setup the next phase
    var next: MissionPhase? {
        MissionPhase(rawValue: rawValue + 1)
    }

    // It allows robot placement
    var allowsPlacement: Bool {
        self == .calibration
    }

    // State witch case will use AR
    var usesAR: Bool {
        switch self {
        case .story, .endStory:
            return false
        case .calibration, .assembly, .howItWorks:
            return true
        }
    }

    static func < (lhs: MissionPhase, rhs: MissionPhase) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

#if DEBUG
extension MissionPhase {

    /// Set by the `-startPhase <case name>` launch argument, e.g.
    /// `-startPhase calibration` in the Xcode scheme. ARKit needs a real device,
    /// so this skips the narrative when you're only testing the AR phases.
    static var debugOverride: MissionPhase? {
        guard let name = UserDefaults.standard.string(forKey: "startPhase") else { return nil }
        return MissionPhase(debugName: name)
    }

    init?(debugName: String) {
        let wanted = debugName.lowercased()
        guard let match = MissionPhase.allCases.first(where: { "\($0)".lowercased() == wanted }) else {
            return nil
        }
        self = match
    }
}
#endif
