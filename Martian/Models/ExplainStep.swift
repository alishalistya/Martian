//
//  ExplainStep.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 09/08/26.
//

import Foundation

struct ExplainStepContent {
    let title: String
    let description: String
}

enum ExplainStepLibrary {
    static let steps: [ExplainStepContent] = [
        ExplainStepContent(
            title: " Step 1: Shine the Light",
            description: "First, my LED Lamp shines a bright white light onto an object. \nThis helps me 'see' the object's color, even when the room isn't very bright!"
        ),
        ExplainStepContent(
            title: " Step 2: Light Bounces Back",
            description: "When the light hits the object, some of it bounces back toward my sensor. \nThe light bouncing back carries clues about the object's color!"
        ),
        ExplainStepContent(
            title: " Step 3: Detect the Colors",
            description: "Now my RGB Sensor Chip gets to work! \nThe reflected light enters my sensor, where tiny color filters separate the red, green, and blue light. \nMy photodiodes then detect each color and turn the light into electrical current!"
        ),
        ExplainStepContent(
            title: " Step 4: Turn Light Into Signals",
            description: "Now the sensor turns the light it detects into electrical signals. \nThese signals carry information about the color back to my brain!"
        ),
        ExplainStepContent(
            title: " Step 5: I Know the Color!",
            description: "The signal then reaches Arduino, my brain! \nIt reads the signals and measures how much red, green, and blue light the sensor detected. \nTogether, these 3 values tell me the color! \nTa-da! Now I know the color!"
        )
    ]
}
