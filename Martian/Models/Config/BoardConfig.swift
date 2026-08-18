//
//  BoardConfig.swift
//  Martian
//
//  Tuning for the repair board.
//

import Foundation

enum BoardConfig {
    // Right axis to the robot
    static let sideOffset: Float = 0.3

    static let width: Float = 0.3
    static let thickness: Float = 0.01

    // MARK: - Arrival

    // Animation Reveal
    static let revealDuration: TimeInterval = 0.5
    static let revealScale: Float = 0.01

    // MARK: - Focus

    static let focusDistance: Float = 0.5
    static let focusHeightDrop: Float = 0.12
    static let focusScale: Float = 1.2

    static let focusTilt: Float = 0.85

    static let focusYawOffset: Float = 0

    static let focusClearance: Float = 0.05

    static let presentSway: Float = 0.21
    static let presentDuration: TimeInterval = 0.7

    static let focusMoveDuration: TimeInterval = 0.9
    static let returnDuration: TimeInterval = 0.8

    // MARK: - Assembly

    static let assemblySize: Float = 0.09

    static let assemblyRevealDuration: TimeInterval = 0.35
    static let assemblyRevealScale: Float = 0.4
    static let assemblyDropHeight: Float = 0.03

    static let bayerSettleDuration: TimeInterval = 0.6

    static let sensorCoreFloatHeight: Float = 0.05
    static let sensorCoreFloatDuration: TimeInterval = 0.8

    static let bayerFilterCoverage: Float = 1
    static let bayerFilterLift: Float = 0

    // MARK: - Inspection

    static let inspectFloatHeight: Float = 0.12
    static let inspectFloatDuration: TimeInterval = 0.8

    static let inspectZoomGain: Float = 2.2
    static let inspectZoomRange: ClosedRange<Float> = 0.5...6

    static let inspectRotationSensitivity: Float = .pi / 180 * 0.4
}
