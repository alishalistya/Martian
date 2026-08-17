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

    // How far it turns each way while it is being shown, and how long that takes.
    static let presentSway: Float = 0.21
    static let presentDuration: TimeInterval = 0.7

    static let focusMoveDuration: TimeInterval = 0.9
    static let returnDuration: TimeInterval = 0.8
}
