//
//  TripperAIApp.swift
//  TripperAI
//
//  Created by 劉耀升 on 2025/12/19.
//

import SwiftUI
import SwiftData
import TipKit

@main
struct TripperAIApp: App {
    // 這裡宣告我們要使用的資料庫模型是 TripPlan
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            TripPlan.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    init() {
        // 設定 TipKit
        try? Tips.configure([
            .displayFrequency(.immediate),
            .datastoreLocation(.applicationDefault)
        ])
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
