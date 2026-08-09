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
            title: "Step 1: Shine the Light",
            description: "First, my LED Lamp shines a bright white light onto an object. This helps me 'see' the object's color, even when the room isn't very bright!"
        ),
        ExplainStepContent(
            title: "Step 2: Light Bounces Back",
            description: "When the light hits the object, some of it bounces back toward me. The color of the object changes which colors of light are reflected!"
        ),
        ExplainStepContent(
            title: "Step 3: Detect the Colors",
            description: "Now my RGB Sensor Chip gets to work! It measures how much red, green, and blue light comes back to me."
        ),
        ExplainStepContent(
            title: "Step 4: Turn Light Into Signals",
            description: "Now the sensor turns the light it detects into electrical signals. These signals carry information about the color back to my brain!"
        ),
        ExplainStepContent(
            title: "Step 5: I Know the Color!",
            description: "Ta-da! Now I know the object's color! Pretty cool, right?"
        )
    ]
}
