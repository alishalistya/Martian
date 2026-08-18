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

    // The four that stop being separate parts once they are all assembled.
    static let filterChips: Set<PartKind> = [
        .filterChipRed, .filterChipGreen, .filterChipBlue, .filterChipClear
    ]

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

    // The dashed outline a toolbox slot shows before the part is found. The four
    // filter chips share one, since they are the same shape in different colours.
    var outlineImageName: String {
        switch self {
        case .ledLights: return "Overlay - LED"
        case .headerPins: return "Overlay - Pins"
        case .rangkaColor: return "Overlay - Base"
        case .photodiode: return "Overlay - Photodiode"
        case .filterChipRed, .filterChipGreen, .filterChipBlue, .filterChipClear:
            return "Overlay - ColorChip"
        }
    }

    // The full-colour art the slot turns into once the part is collected.
    var collectedImageName: String {
        switch self {
        case .ledLights: return "2D - LED"
        case .headerPins: return "2D - Pins"
        case .rangkaColor: return "2D - Base"
        case .photodiode: return "2D - Photodiode"
        case .filterChipRed: return "2D - RedFilter"
        case .filterChipGreen: return "2D - Greenfilter"
        case .filterChipBlue: return "2D - Bluefilter"
        case .filterChipClear: return "2D - Clearfilter"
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
