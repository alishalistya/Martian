//
//  EndingSceneModel.swift
//  Martian
//
//  Created by Arifa Eva Celinia Candra on 09/08/26.
//

import Foundation

/// Every beat of the ending cutscene, in order.
enum EndingScene: Equatable {
    case message    // robot jumps happily + farewell caption
    case launch     // rocket sits on Mars, then lifts off
    case finished   // sequence done
}
