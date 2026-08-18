//
//  RobotVisionScript.swift
//  Martian
//
//  What the robot says from inside the visor, given the parts on the board.
//

import Foundation

enum RobotVisionScript {
    static let baseOnly = """
    The BASE is there,
    but I need to connect the wires...
    """

    static let looseParts = """
    I need to connect these components into some container.
    What would that component be...?
    """

    static let basePhotodiode = """
    Hmmm.. there,
    but I need to connect the wires...
    """

    static let basePins = """
    Hmm...
    I need a component that can process these lights...
    """

    static let baseWired = """
    I still can't see any colors...
    Can you help me find other components?
    """

    static let someColor = """
    Hmmm... the color isn't clear.
    I think you need more colors.
    """

    static let filterComplete = """
    The filter is complete, the colors are coming through...
    but the picture still isn't right. What else am I missing?
    """

    static let complete = "Yeayy! Finally, I can see the colors again."

    /// The line for what is on the board. The base asks first: nothing is
    /// connected to anything without it, so as long as it is missing the robot
    /// asks for it rather than for anything else. With it down, the chips
    /// outrank the rest — the moment colour is coming through, that is what
    /// there is to say — and below them the pins and the photodiode pick the
    /// line. Every combination lands somewhere; `nil` is an empty board.
    static func line(for assembledParts: Set<PartKind>) -> String? {
        guard assembledParts.count < PartKind.allCases.count else { return complete }

        guard assembledParts.contains(.rangkaColor) else {
            return assembledParts.isEmpty ? nil : looseParts
        }

        let chips = assembledParts.intersection(PartKind.filterChips)
        if chips == PartKind.filterChips { return filterComplete }
        if !chips.isEmpty { return someColor }

        switch (assembledParts.contains(.headerPins), assembledParts.contains(.photodiode)) {
        case (true, true): return baseWired
        case (false, true): return basePhotodiode
        case (true, false): return basePins
        case (false, false): return baseOnly
        }
    }
}
