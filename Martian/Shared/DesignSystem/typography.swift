//
//  typography.swift
//  Martian
//
//  Created by Shem Josh Lowell on 07/08/26.
//

import SwiftUI

enum Typography {
    static let labelSize: CGFloat = 15
    static let captionSize: CGFloat = 20
    static let storySize: CGFloat = 28
    static let questTitleSize: CGFloat = 40

    static func label(_ scale: LayoutScale) -> Font {
        .custom("SudoVar-Regular", size: scale.type(labelSize))
    }
    
    static func caption(_ scale: LayoutScale) -> Font {
        .custom("SudoVar-Regular", size: scale.type(captionSize))
    }

    static func story(_ scale: LayoutScale) -> Font {
        .custom("SudoVar-Regular", size: scale.type(storySize))
    }

    static func questTitle(_ scale: LayoutScale) -> Font {
        .custom("SudoVar-Regular", size: scale.type(questTitleSize)).bold()
    }
}
