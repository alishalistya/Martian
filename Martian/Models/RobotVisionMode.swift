//
//  RobotVisionMode.swift
//  Martian
//
//  What the robot's colour sensor can still do, given the parts on the board.
//

import Foundation

nonisolated struct ColorChannels: OptionSet {
    let rawValue: Int

    static let red = ColorChannels(rawValue: 1 << 0)
    static let green = ColorChannels(rawValue: 1 << 1)
    static let blue = ColorChannels(rawValue: 1 << 2)

    static let all: ColorChannels = [.red, .green, .blue]
}

nonisolated struct RobotVisionMode: Equatable {

    enum Defect {
        case none
        case frozen
        case noise
        case pixelated
    }

    var defect: Defect = .none

    var channels: ColorChannels = []

    /// No clear chip, so nothing reads total light and the picture comes out dim.
    var isDim: Bool = false

    var isColorBlind: Bool { channels.isEmpty }

    var isIntact: Bool { defect == .none && channels == .all && !isDim }

    static let colorBlind = RobotVisionMode()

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

        isDim = !assembledParts.contains(.filterChipClear)
    }

    private init() {}
}

private extension PartKind {
    var colorChannel: ColorChannels {
        switch self {
        case .filterChipRed: return .red
        case .filterChipGreen: return .green
        case .filterChipBlue: return .blue
        default: return []
        }
    }
}
