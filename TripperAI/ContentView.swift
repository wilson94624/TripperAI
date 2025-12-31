//
//  ContentView.swift
//  TripperAI
//
//  Created by 劉耀升 on 2025/12/19.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            // 第一個分頁：首頁
            HomeView()
                .tabItem {
                    Label("規劃行程", systemImage: "map.fill")
                }
            
            // 第二個分頁：收藏紀錄
            HistoryView()
                .tabItem {
                    Label("我的收藏", systemImage: "heart.text.square.fill")
                }
        }
    }
}

#Preview {
    ContentView()
}
