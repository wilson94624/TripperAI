//
//  HistoryView.swift
//  TripperAI
//
//  Created by 劉耀升 on 2025/12/19.
//

import SwiftUI
import SwiftData

struct HistoryView: View {
    // 1. 使用 @Query 自動查詢資料庫，並按時間倒序排列
    @Query(sort: \TripPlan.createDate, order: .reverse) private var trips: [TripPlan]
    
    // 2. 取得資料庫操作權限 (為了刪除功能)
    // 2. 取得資料庫操作權限 (為了刪除功能)
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        NavigationStack {
            ZStack {
                // 背景圖片
                Image("travel_background")
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(minWidth: 0, maxWidth: .infinity)
                    .ignoresSafeArea()
                    .overlay(Color.black.opacity(0.2)) // 增加暗色遮罩
                
                if trips.isEmpty {
                    ContentUnavailableView(
                        "尚無行程",
                        systemImage: "tray.fill",
                        description: Text("快去首頁規劃第一個 AI 旅程吧！")
                    )
                } else {
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            ForEach(trips) { trip in
                                NavigationLink(destination: TripResultView(trip: trip)) {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 6) {
                                            Text(trip.title)
                                                .font(.headline)
                                                .foregroundStyle(.primary)
                                            Text(trip.createDate.formatted(date: .abbreviated, time: .shortened))
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        VStack(alignment: .trailing) {
                                            Text("\(trip.stops.count) 個景點")
                                                .font(.caption)
                                                .fontWeight(.bold)
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 4)
                                                .background(Color.blue.opacity(0.1))
                                                .foregroundStyle(.blue)
                                                .clipShape(Capsule())
                                            
                                            Image(systemName: "chevron.right")
                                                .font(.caption)
                                                .foregroundStyle(.gray)
                                        }
                                    }
                                    .padding()
                                    .background(Color.white.opacity(0.9))
                                    .cornerRadius(16)
                                    .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
                                }
                                .buttonStyle(PlainButtonStyle()) // 避免整塊變藍色
                            }
                            .onDelete(perform: deleteItems)
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("我的收藏")
        }
    }

    // 刪除功能
    private func deleteItems(offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                modelContext.delete(trips[index])
            }
        }
    }
}

#Preview {
    // 預覽需要一個假的 Container，稍微進階一點，先給空預覽即可
    HistoryView()
}
