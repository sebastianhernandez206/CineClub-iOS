//
//  Item.swift
//  CineClub
//
//  Created by sebastian Hernandez on 19/11/26.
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
