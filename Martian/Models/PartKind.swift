//
//  PartKind.swift
//  Martian
//
//  The five scattered parts the user hunts down.
//

import Foundation

enum PartKind: String, CaseIterable, Identifiable, Hashable {
    case ledLights
    case headerPin1
    case headerPin2
    case rangkaColor
    case photodiode

    var id: String { rawValue }

    // The prim to load out of the shared scene.
    var prim: String {
        switch self {
        case .ledLights: return MartianScene.ledLights
        case .headerPin1: return MartianScene.headerPin1
        case .headerPin2: return MartianScene.headerPin2
        case .rangkaColor: return MartianScene.rangkaColor
        case .photodiode: return MartianScene.photodiode
        }
    }

    var displayName: String {
        switch self {
        case .ledLights: return "LED Array"
        case .headerPin1: return "Header Pins A"
        case .headerPin2: return "Header Pins B"
        case .rangkaColor: return "Sensor Board"
        case .photodiode: return "Photodiode"
        }
    }
}
