//
//  AssemblyModel.swift
//  Martian
//
//  Sub-state within `MissionPhase.assembly`.
//

import Foundation

enum AssemblyScript {
    static let intro = """
    Ohhh... now I get it!
    My color sensor is broken.
    Can you help me fix it?
    """

    static let boardTitle = "Workboard"
    static let board = """
    This is the Work board! You can assemble my color sensor here. \
    Just drag and drop the component here.
    """

    static let missingComponents = """
    Hmm.. But where are the components?
    I need you to help me gather the Color Sensor Component first.
    """

    static let bayerFilter = """
    Whoa! A bayer filter.
    This helps me filter the colors!
    """

    static let sensorCore = """
    That's the core of my *color sensor*!
    Whoaaaa!!! Can I see colors now?
    """

    // The last word on the assembly: its question is answered by the button
    // tracked to the finished sensor, so the card carries none of its own.
    static let sensorComplete = """
    Yay, you did it! All components are assembled and now my sensor can work perfectly!
    Great work! Wanna see how my eyes works?
    """

    static let firstPartPlaced = """
    Found one!
    Tap me to see from my view, can I see colors yet?
    """

    static let checkVision = """
    Alright, another one!
    Tap me to see from my view, can I see colors yet?
    """
}

// The robot's asides, which interrupt the hunt one card at a time.
enum AssemblyAside: Equatable {
    case bayerFilter
    case sensorCore
    // The board was empty until this drop, so the robot greets it differently.
    case checkVision(isFirst: Bool)

    var line: String {
        switch self {
        case .bayerFilter: return AssemblyScript.bayerFilter
        case .sensorCore: return AssemblyScript.sensorCore
        case .checkVision(let isFirst):
            return isFirst ? AssemblyScript.firstPartPlaced : AssemblyScript.checkVision
        }
    }

    // This one has no button: tapping the pulsing robot is what dismisses it.
    var awaitsRobotTap: Bool {
        if case .checkVision = self { return true }
        return false
    }
}

enum AssemblyStage: Int, Comparable {
    case intro
    case boardPlaced
    case searchingForParts
    case capturingPart
    case inspectingPart
    case partsCollected

    var isHuntingParts: Bool { self == .searchingForParts }

    static func < (lhs: AssemblyStage, rhs: AssemblyStage) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

// Which way to turn to bring a hunted part back on screen.
enum TurnHint {
    case left
    case right

    var systemImage: String {
        switch self {
        case .left: return "arrow.turn.up.left"
        case .right: return "arrow.turn.up.right"
        }
    }

    var label: String {
        switch self {
        case .left: return "Turn left"
        case .right: return "Turn right"
        }
    }
}
