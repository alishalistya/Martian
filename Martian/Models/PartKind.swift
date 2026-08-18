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

    // Also the title on the card the robot shows once the part is in hand.
    var displayName: String {
        switch self {
        case .ledLights: return "LED"
        case .headerPins: return "Pins"
        case .rangkaColor: return "Base"
        case .photodiode: return "Photodiode Array"
        case .filterChipRed: return "Red Filter"
        case .filterChipGreen: return "Green Filter"
        case .filterChipBlue: return "Blue Filter"
        case .filterChipClear: return "Clear Filter"
        }
    }

    /// What the robot says about the part it just got back. Edited here alone,
    /// like `StoryScript` and `GreetingScript`.
    var explanation: String {
        switch self {
        case .photodiode:
            return """
            Whoa, and these tiny squares are my Photodiodes!
            They catch the light that passes through my color filters and turn it into tiny electrical signals.
            These signals tell me how much light I detected!
            """
        case .ledLights:
            return """
            Oh! That's my LED!
            It shines bright white light onto whatever I'm looking at. This helps me see which colors bounce back to me.
            It also gives my sensor enough light to detect colors, even when it's a little dark!
            """
        case .rangkaColor:
            return """
            And this is my Base!
            It holds all my tiny parts together and keeps everything in place.
            """
        case .headerPins:
            return """
            These are my Pins!
            They carry electrical signals from my sensor to the rest of my body.
            Think of them like little roads carrying my color information along the way!
            """
        case .filterChipRed:
            return """
            Hey, that's my Red Filter!
            It lets red light pass through while blocking most other colors.
            This helps me find out how much red light is coming back to me!
            """
        case .filterChipGreen:
            return """
            And this is my Green Filter!
            It lets green light pass through while blocking most other colors.
            This helps me find out how much green light is coming back to me!
            """
        case .filterChipBlue:
            return """
            Woohoo! My Blue Filter!
            It lets blue light pass through while blocking most other colors.
            This helps me find out how much blue light is coming back to me!
            """
        case .filterChipClear:
            return """
            Oh! And that's my Clear Filter!
            It lets all kinds of light pass through without picking just one color.
            This helps me measure how much total light is coming back to me!
            """
        }
    }
}
