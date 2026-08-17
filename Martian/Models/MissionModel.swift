//
//  MissionModel.swift
//  Martian
//
//  The top-level flow the user moves through.
//

import Foundation

enum MissionPhase: Int, CaseIterable, Comparable {
    case story
    case calibration
    case assembly
    case howItWorks
    case endStory

    var next: MissionPhase? {
        MissionPhase(rawValue: rawValue + 1)
    }

    // Only calibration places the robot.
    var allowsPlacement: Bool {
        self == .calibration
    }

    // The contiguous group that shares one AR session.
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
    /// `-startPhase calibration` in the Xcode scheme.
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
