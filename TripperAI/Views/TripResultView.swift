import SwiftUI
import MapKit
import SwiftData

struct TripResultView: View {
    let trip: TripPlan
    
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) var openURL
    
    var body: some View {
        ZStack {
            // 1. 背景圖片 (與首頁一致)
            Image("travel_background")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(minWidth: 0, maxWidth: .infinity)
                .ignoresSafeArea()
                .overlay(Color.black.opacity(0.3)) // 稍微加深遮罩，保證內容可讀性
            
            VStack(spacing: 0) {
                // 上方地圖區塊
                Map {
                    ForEach(trip.stops.sorted(by: { $0.orderIndex < $1.orderIndex })) { stop in
                        Marker(stop.name, coordinate: CLLocationCoordinate2D(latitude: stop.latitude, longitude: stop.longitude))
                            .tint(colorForType(stop.type))
                    }
                    
                    if trip.stops.count > 1 {
                        MapPolyline(coordinates: trip.stops.sorted(by: { $0.orderIndex < $1.orderIndex }).map {
                            CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude)
                        })
                        .stroke(.blue, lineWidth: 3)
                    }
                }
                .frame(height: 300)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .padding(.horizontal)
                .padding(.top, 10) // 避開導航列
                .shadow(radius: 5)
                
                // 行程列表 (改用 ScrollView + LazyVStack 移除 List 白邊)
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(trip.stops.sorted(by: { $0.orderIndex < $1.orderIndex })) { stop in
                             HStack(alignment: .top, spacing: 15) {
                                // 左側時間軸線
                                VStack(spacing: 0) {
                                    Circle()
                                        .fill(colorForType(stop.type))
                                        .frame(width: 12, height: 12)
                                        .background(Circle().fill(.white.opacity(0.8)).padding(-2))
                                    
                                    Rectangle()
                                        .fill(Color.white.opacity(0.3)) // 改用半透明白色線條
                                        .frame(width: 2)
                                        .frame(maxHeight: .infinity)
                                }
                                .padding(.top, 6)
                                
                                // 右側內容卡片 (毛玻璃風格)
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text(stop.type)
                                            .font(.caption2)
                                            .fontWeight(.bold)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(colorForType(stop.type).opacity(0.2))
                                            .foregroundStyle(colorForType(stop.type)) // 保持文字顏色鮮明
                                            .clipShape(Capsule())
                                        
                                        Spacer()
                                        
                                        Text("#\(stop.orderIndex)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    
                                    Text(stop.name)
                                        .font(.title3)
                                        .fontWeight(.bold)
                                        .foregroundStyle(.primary)
                                    
                                    if !stop.comment.isEmpty {
                                        Text(stop.comment)
                                            .font(.callout)
                                            .foregroundStyle(.secondary)
                                    }
                                    
                                    // 評分與連結
                                    HStack {
                                        if stop.googleRating > 0 {
                                            HStack(spacing: 4) {
                                                Image(systemName: "star.fill")
                                                    .foregroundStyle(.orange)
                                                    .font(.caption)
                                                Text(String(format: "%.1f", stop.googleRating))
                                                    .font(.caption)
                                                    .fontWeight(.medium)
                                                    .foregroundStyle(.secondary)
                                            }
                                            .padding(6)
                                            .background(Color.orange.opacity(0.1))
                                            .cornerRadius(6)
                                        }
                                        
                                        Spacer()
                                        
                                        if (stop.type == "Food" || stop.type == "Lunch" || stop.type == "Dinner"),
                                           let url = stop.tabelogURL {
                                            Link(destination: url) {
                                                HStack(spacing: 4) {
                                                    Image(systemName: "magnifyingglass")
                                                    Text("食記")
                                                }
                                                .font(.caption)
                                                .fontWeight(.bold)
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                                .background(Color.red.opacity(0.8))
                                                .foregroundStyle(.white)
                                                .clipShape(Capsule())
                                            }
                                        }
                                    }
                                }
                                .padding()
                                .background(.ultraThinMaterial) // 毛玻璃背景
                                .cornerRadius(16)
                                .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                            }
                        }
                    }
                    .padding()
                    
                    // 底部按鈕區 (透明背景 + 懸浮按鈕)
                    Button(action: {
                        openGoogleMapsRoute(stops: trip.stops)
                    }) {
                        HStack {
                            Image(systemName: "map.fill")
                            Text("在 Google Maps 開啟路線")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            LinearGradient(colors: [.green, .mint], startPoint: .leading, endPoint: .trailing)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(radius: 5)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 20)
                }
            }
        }
        .navigationTitle(trip.title)
        .navigationBarTitleDisplayMode(.inline)
        // 確保導航列透明，讓背景圖片透出來
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: saveTrip) {
                    Text("儲存")
                        .fontWeight(.medium)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                        .background(.ultraThinMaterial) // 按鈕也用毛玻璃
                        .foregroundStyle(.blue)
                        .clipShape(Capsule())
                }
            }
        }
    }
    
    // MARK: - Helper Functions
    
    // 調整顏色以適應毛玻璃背景
    private func colorForType(_ type: String) -> Color {
        if type == "Start" || type == "End" { return .gray }
        if type.contains("Food") || type == "Lunch" || type == "Dinner" { return .orange }
        return .blue
    }
    
    private func saveTrip() {
        modelContext.insert(trip)
        dismiss()
    }
    
    private func openGoogleMapsRoute(stops: [TripStop]) {
        let sortedStops = stops.sorted { $0.orderIndex < $1.orderIndex }
        guard let start = sortedStops.first else { return }
        
        var components = URLComponents(string: "https://www.google.com/maps/dir/?")!
        var queryItems: [URLQueryItem] = [
            URLQueryItem(name: "api", value: "1"),
            URLQueryItem(name: "travelmode", value: "driving")
        ]
        
        queryItems.append(URLQueryItem(name: "origin", value: start.name))
        
        if let end = sortedStops.last, sortedStops.count > 1 {
            queryItems.append(URLQueryItem(name: "destination", value: end.name))
            let waypoints = sortedStops.dropFirst().dropLast()
            if !waypoints.isEmpty {
                let waypointsStr = waypoints.map { $0.name }.joined(separator: "|")
                queryItems.append(URLQueryItem(name: "waypoints", value: waypointsStr))
            }
        } else {
            queryItems.append(URLQueryItem(name: "destination", value: start.name))
            queryItems.removeAll { $0.name == "origin" }
        }
        
        components.queryItems = queryItems
        
        if let url = components.url {
            openURL(url)
        }
    }
}
