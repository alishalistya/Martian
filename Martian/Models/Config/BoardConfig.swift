//
//  BoardConfig.swift
//  Martian
//
//  Tuning for the repair board.
//

import Foundation

enum BoardConfig {
    // How far out along the robot's viewer-right axis the board lands.
    static let sideOffset: Float = 0.3

    static let width: Float = 0.3
    static let thickness: Float = 0.01

    // MARK: - Arrival

    // How long the board takes to grow into place once it is set down.
    static let revealDuration: TimeInterval = 0.5

    // The scale it grows from — small enough to read as an arrival, not a pop.
    static let revealScale: Float = 0.01

    // MARK: - Focus

    /// The camera cannot be flown in an AR session, so the board comes to the
    /// viewer instead: it glides to arm's length, turns, and settles back.
    static let focusDistance: Float = 0.5
    static let focusHeightDrop: Float = 0.12
    static let focusScale: Float = 1.2

    // How far the board tips out of flat: 0 leaves it lying down, 1 stands it
    // face-on to the viewer.
    static let focusTilt: Float = 0.85

    // Spins the board within its own plane, if the wrong edge ends up forward.
    static let focusYawOffset: Float = 0

    // How much room the presented board leaves around the robot.
    static let focusClearance: Float = 0.05

    // How far it turns each way while it is being shown, and how long that takes.
    static let presentSway: Float = 0.21
    static let presentDuration: TimeInterval = 0.7

    static let focusMoveDuration: TimeInterval = 0.9
    static let returnDuration: TimeInterval = 0.8

    // MARK: - Assembly

    // How wide the assembled sensor stands on the board, longest edge first.
    static let assemblySize: Float = 0.09

    // How a dropped part arrives: from small, and from a little way above.
    static let assemblyRevealDuration: TimeInterval = 0.35
    static let assemblyRevealScale: Float = 0.4
    static let assemblyDropHeight: Float = 0.03

    // How long the Bayer filter takes to settle back after its timeline pops it up.
    static let bayerSettleDuration: TimeInterval = 0.6

    // How far the photodiode and its filter lift off the board when they meet,
    // and how long that takes.
    static let sensorCoreFloatHeight: Float = 0.05
    static let sensorCoreFloatDuration: TimeInterval = 0.8

    // How much of the photodiode's die the filter covers, and how far it floats
    // above it, as a multiple of the die's own height.
    static let bayerFilterCoverage: Float = 1
    static let bayerFilterLift: Float = 0

    // MARK: - Inspection

    // How far the finished sensor floats off the board to be turned over, and
    // how long that lift takes.
    static let inspectFloatHeight: Float = 0.12
    static let inspectFloatDuration: TimeInterval = 0.8

    // Pinch sensitivity while it is up, and how far it can be zoomed.
    static let inspectZoomGain: Float = 2.2
    static let inspectZoomRange: ClosedRange<Float> = 0.5...6

    // Drag-to-rotate sensitivity, in radians per point of translation.
    static let inspectRotationSensitivity: Float = .pi / 180 * 0.4
}
