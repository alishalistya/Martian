//
//  PartKind.swift
//  Martian
//
//  The scattered parts the user hunts down.
//

import Foundation

enum PartKind: String, CaseIterable, Identifiable, Hashable {
    case ledLights
    case headerPins
    case rangkaColor
    case photodiode
    case filterChipRed
    case filterChipGreen
    case filterChipBlue
    case filterChipClear

    var id: String { rawValue }

    // The prims to load out of the shared scene. Header pins A and B come in
    // as one hunted unit, so this is a list rather than a single name.
    var prims: [String] {
        switch self {
        case .ledLights: return [MartianScene.ledLights]
        case .headerPins: return [MartianScene.headerPin1, MartianScene.headerPin2]
        case .rangkaColor: return [MartianScene.rangkaColor]
        case .photodiode: return [MartianScene.photodiode]
        case .filterChipRed: return [MartianScene.filterChipRed]
        case .filterChipGreen: return [MartianScene.filterChipGreen]
        case .filterChipBlue: return [MartianScene.filterChipBlue]
        case .filterChipClear: return [MartianScene.filterChipClear]
        }
    }

    var displayName: String {
        switch self {
        case .ledLights: return "LED Array"
        case .headerPins: return "Header Pins"
        case .rangkaColor: return "Sensor Board"
        case .photodiode: return "Photodiode"
        case .filterChipRed: return "Red Filter Chip"
        case .filterChipGreen: return "Green Filter Chip"
        case .filterChipBlue: return "Blue Filter Chip"
        case .filterChipClear: return "Clear Filter Chip"
        }
    }
}
