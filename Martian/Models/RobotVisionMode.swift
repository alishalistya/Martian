//
//  RobotVisionMode.swift
//  Martian
//
//  What the robot's colour sensor can still do, given the parts on the board.
//

import Foundation

/// Which of the sensor's colour channels are reading, one per filter chip.
/// Nonisolated, like the mode it belongs to: the render thread reads both.
nonisolated struct ColorChannels: OptionSet {
    let rawValue: Int

    static let red = ColorChannels(rawValue: 1 << 0)
    static let green = ColorChannels(rawValue: 1 << 1)
    static let blue = ColorChannels(rawValue: 1 << 2)

    static let all: ColorChannels = [.red, .green, .blue]
}

nonisolated struct RobotVisionMode: Equatable {

    /// The one thing most broken about the sensor right now.
    enum Defect {
        case none
        case frozen
        case noise
        case pixelated
    }

    var defect: Defect = .none

    /// Colour comes from the filter chips, so it arrives one channel at a time.
    var channels: ColorChannels = []

    /// No chip is passing colour, so the world is only brightness.
    var isColorBlind: Bool { channels.isEmpty }

    /// Nothing left to draw: the sensor is whole and the world is itself again.
    var isIntact: Bool { defect == .none && channels == .all }

    /// The robot's own eyes at the start of the mission — colour-blind, nothing else.
    static let colorBlind = RobotVisionMode()

    /// No housing outranks a dead detector, which outranks no light, which
    /// outranks no data path. The base is first because nothing is connected to
    /// anything without it — every other part could be on the board and the
    /// sensor would still read nothing, so the picture must never come out
    /// clear while it is missing. The clear chip is the unfiltered path and
    /// carries no colour of its own, so it is the one chip that changes
    /// nothing here.
    @MainActor init(assembledParts: Set<PartKind>) {
        if !assembledParts.contains(.rangkaColor) {
            defect = .frozen
        } else if !assembledParts.contains(.photodiode) {
            defect = .frozen
        } else if !assembledParts.contains(.ledLights) {
            defect = .noise
        } else if !assembledParts.contains(.headerPins) {
            defect = .pixelated
        } else {
            defect = .none
        }

        for part in assembledParts {
            channels.formUnion(part.colorChannel)
        }
    }

    private init() {}
}

private extension PartKind {
    // The channel a chip opens up; empty for everything that is not one.
    var colorChannel: ColorChannels {
        switch self {
        case .filterChipRed: return .red
        case .filterChipGreen: return .green
        case .filterChipBlue: return .blue
        default: return []
        }
    }
}
