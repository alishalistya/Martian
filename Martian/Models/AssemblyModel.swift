//
//  AssemblyModel.swift
//  Martian
//
//  Sub-state within `MissionPhase.assembly`.
//

import Foundation

// The robot's lines through assembly.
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
}

// Set the board down beside the robot, hunt the scattered parts, capture each one.
enum AssemblyStage: Int, Comparable {
    case intro
    case boardPlaced
    case searchingForParts
    case capturingPart
    case partsCollected

    var instruction: String {
        switch self {
        case .intro:
            return "The robot took damage on the way down."
        // Drawn by the robot's Workboard card instead, like `.intro`.
        case .boardPlaced:
            return "The workbench is ready beside the robot."
        case .searchingForParts:
            return "The parts scattered on impact — turn and look for them."
        case .capturingPart:
            return "Step closer and line the part up with the outline."
        case .partsCollected:
            return "Every part is in your toolbox."
        }
    }

    // True while the parts are in the world and the hunt system should run.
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
