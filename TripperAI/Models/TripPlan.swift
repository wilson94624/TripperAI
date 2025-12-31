//
//  TripPlan.swift
//  TripperAI
//
//  Created by 劉耀升 on 2025/12/19.
//
import Foundation
import SwiftData
import CoreLocation

// 這是整趟旅程的計畫表
@Model
final class TripPlan {
    var id: UUID
    var title: String          // e.g. "京都悠閒一日遊"
    var createDate: Date
    
    // 這裡用關聯 (Relationship) 連結所有的站點，並設定連動刪除
    @Relationship(deleteRule: .cascade)
    var stops: [TripStop]
    
    init(title: String, stops: [TripStop] = []) {
        self.id = UUID()
        self.title = title
        self.createDate = Date()
        self.stops = stops
    }
}

// 這是旅程中的每一個「站點」
@Model
final class TripStop {
    var id: UUID
    var name: String           // 地點名稱
    var type: String           // 標記類型: "Start", "Morning", "Lunch", "Spot", "Dinner", "End"
    var latitude: Double
    var longitude: Double
    var address: String
    var googleRating: Double   // Google 評分
    var userRatingsTotal: Int  // 評論數
    var comment: String        // AI 給的短評
    var orderIndex: Int        // 排序用，確保行程順序是對的
    
    init(name: String, type: String, latitude: Double, longitude: Double, address: String, googleRating: Double, userRatingsTotal: Int, comment: String, orderIndex: Int) {
        self.id = UUID()
        self.name = name
        self.type = type
        self.latitude = latitude
        self.longitude = longitude
        self.address = address
        self.googleRating = googleRating
        self.userRatingsTotal = userRatingsTotal
        self.comment = comment
        self.orderIndex = orderIndex
    }
    
    // 計算屬性：產生 Tabelog 搜尋連結 (不會存入資料庫，即時計算)
    var tabelogURL: URL? {
        let query = "\(name) tabelog"
        guard let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else { return nil }
        return URL(string: "https://www.google.com/search?q=\(encoded)")
    }
}
