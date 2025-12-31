//
//  AppTips.swift
//  TripperAI
//
//  Created by TripperAI Assistant on 2025/12/31.
//

import Foundation
import TipKit

struct InterestsTip: Tip {
    var title: Text {
        Text("告訴 AI 你的喜好")
    }

    var message: Text? {
        Text("輸入例如「喜歡古蹟」、「想吃海鮮」等，讓行程更符合你的需求！")
    }

    var image: Image? {
        Image(systemName: "star.bubble")
    }
}
