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
