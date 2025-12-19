//
//  Item.swift
//  TripperAI
//
//  Created by 劉耀升 on 2025/12/19.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
