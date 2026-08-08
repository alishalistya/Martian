//
//  StorySceneModel.swift
//  Martian
//
//  Created by Arifa Eva Celinia Candra on 08/08/26.
//

enum StoryScene: Equatable {
    case start          // title + Play button
    case flying         // rocket crossing space, asteroid incoming
    case impact         // collision burst + screen shake
    case crashed        // wreckage on Mars, robot unconscious
    case waking         // robot sits up, dizzy, "...?"
    case finished       // sequence done, ready to hand off to the real app
}
