import SwiftUI
import CoreLocation
import SwiftData
import MapKit
import FoundationModels

@Observable
class TripViewModel {
    
    var isLoading = false
    var errorMessage: String?
    var showResult = false
    var generatedTrip: TripPlan?
    
    private let session = LanguageModelSession()
    
    // 🚀 改動 1: 增加 days 和 interests 參數
    func planTrip(destination: String, days: Int, interests: String) async {
        await MainActor.run {
            self.isLoading = true
            self.errorMessage = nil
        }
        
        do {
            print("搜尋座標: \(destination)...")
            let searchRequest = MKLocalSearch.Request()
            searchRequest.naturalLanguageQuery = destination
            let search = MKLocalSearch(request: searchRequest)
            let mapResponse = try await search.start()
            
            guard let targetLocation = mapResponse.mapItems.first?.location.coordinate else {
                throw NSError(domain: "App", code: -1, userInfo: [NSLocalizedDescriptionKey: "找不到這個地方"])
            }
            
            // 🚀 改動 2: 動態計算需要的景點數量 (每天 3-4 個點)
            let minSpots = days * 3
            let maxSpots = days * 4
            
            var rawAIResponse: String = ""
            var jsonData: Data? // 🚀 修正: 補回遺失的宣告
            
            do {
                // 🚀 改動 3: Prompt 加入天數與數量要求 + 旅遊偏好
                let prompt = """
                You are a travel expert. Plan a \(days)-day trip to \(destination).
                
                User's Travel Style / Interests: "\(interests)"
                (If specified, prioritize these interests, but ensure the trip is well-rounded.)
                
                Requirements:
                1. Recommend \(minSpots) to \(maxSpots) unique spots.
                2. Provide a balanced mix of "Sightseeing" and "Food".
                   - Even if the user asks for food, include 1-2 nearby sightseeing spots for balance.
                   - Even if the user asks for sightseeing, include 1-2 nice restaurants.
                3. Use Traditional Chinese (繁體中文) for keywords.
                4. Do NOT recommend hotels.
                5. STRICTLY NO DUPLICATES: Each recommended spot must be different.
                6. LOCATION CONSTRAINT: All spots MUST be located physically inside \(destination). Do NOT recommend places in other cities.
                
                Return ONLY a JSON array:
                [
                  { "keyword": "...", "type": "Sightseeing", "reason": "..." },
                  { "keyword": "...", "type": "Food", "reason": "..." }
                ]
                """
                
                print("呼叫 AI (天數: \(days))...")
                let aiResponse = try await session.respond(to: prompt)
                rawAIResponse = aiResponse.content
                print("RAW AI RESPONSE:\n\(rawAIResponse)") // 🛑 DEBUG: 印出原始回應
                
                if let cleanJson = cleanJsonString(aiResponse.content) {
                    jsonData = cleanJson.data(using: .utf8)
                }
            } catch {
                print("⚠️ AI 失敗: \(error.localizedDescription)")
                print("⚠️ 原始內容: \(rawAIResponse)") // 🛑 DEBUG: 確保知道壞在哪
                print("⚠️ 切換備用數據。")
                let mockJSON = generateMockJSON(for: destination, days: days)
                jsonData = mockJSON.data(using: .utf8)
            }
            
            guard let validData = jsonData else {
                throw NSError(domain: "AI", code: -1, userInfo: [NSLocalizedDescriptionKey: "無法生成數據"])
            }
            
            struct AIRecommendation: Codable {
                let keyword: String
                let type: String
                let reason: String
            }
            
            let recommendations = try JSONDecoder().decode([AIRecommendation].self, from: validData)
            
            // --- 搜尋並收集所有地點 ---
            var unsortedStops: [TripStop] = []
            // 用來檢查重複的 Set (儲存標準化後的名稱)
            var addedNames: Set<String> = []
            
            // 加入起點
            let startStop = TripStop(
                name: destination, type: "Start", latitude: targetLocation.latitude, longitude: targetLocation.longitude,
                address: "起點", googleRating: 0, userRatingsTotal: 0, comment: "旅程起點", orderIndex: 0
            )
            unsortedStops.append(startStop)
            addedNames.insert(destination.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).lowercased())
            
            for rec in recommendations {
                let places = await GooglePlacesManager.shared.searchPlaces(
                    keyword: rec.keyword,
                    location: targetLocation,
                    regionName: destination
                )
                
                if let bestPlace = places.first {
                    // 🛑 代碼層級去重：檢查名字是否已存在
                    let cleanName = bestPlace.displayName.text.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).lowercased()
                    
                    // 1. 檢查完全符合的名字
                    if addedNames.contains(cleanName) {
                        print("⚠️ 跳過重複地點: \(bestPlace.displayName.text)")
                        continue
                    }
                    
                    // 2. 檢查包含關係 (例如 "蓬萊軒" 和 "蓬萊軒 本店")
                    let isDuplicate = addedNames.contains { existing in
                        return existing.contains(cleanName) || cleanName.contains(existing)
                    }
                    
                    if isDuplicate {
                         print("⚠️ 跳過相似地點: \(bestPlace.displayName.text)")
                         continue
                    }
                    
                    // 簡單判斷類型
                    let isFood = rec.type.lowercased().contains("food") || rec.type.contains("餐廳")
                    let finalType = isFood ? "Food" : "Spot"
                    
                    // 暫時 orderIndex 填 0，等等重新排序
                    unsortedStops.append(bestPlace.toTripStop(type: finalType, order: 0, comment: rec.reason))
                    addedNames.insert(cleanName)
                }
            }
            
            // 🚀 改動 4: 執行路徑優化 (Nearest Neighbor Algorithm)
            let sortedStops = optimizeRoute(stops: unsortedStops)
            
            let newPlan = TripPlan(title: "\(destination) \(days)日遊", stops: sortedStops)
            
            await MainActor.run {
                self.generatedTrip = newPlan
                self.isLoading = false
                self.showResult = true
            }
            
        } catch {
            await MainActor.run {
                self.errorMessage = "錯誤: \(error.localizedDescription)"
                self.isLoading = false
            }
        }
    }
    
    // 🚀 路徑優化演算法 (貪婪法：每次都找最近的下一個點)
    private func optimizeRoute(stops: [TripStop]) -> [TripStop] {
        guard !stops.isEmpty else { return [] }
        
        var remaining = stops
        var sorted: [TripStop] = []
        
        // 1. 找出起點 (Type == "Start")，如果沒有就拿第一個
        guard let startIndex = remaining.firstIndex(where: { $0.type == "Start" }) else {
            return stops // 沒起點就不排了
        }
        
        var current = remaining.remove(at: startIndex)
        current.orderIndex = 0
        sorted.append(current)
        
        // 2. 迴圈找最近的點
        var orderCounter = 1
        while !remaining.isEmpty {
            // 找出距離 current 最近的點
            if let nearestIndex = remaining.indices.min(by: { indexA, indexB in
                let locCurrent = CLLocation(latitude: current.latitude, longitude: current.longitude)
                let locA = CLLocation(latitude: remaining[indexA].latitude, longitude: remaining[indexA].longitude)
                let locB = CLLocation(latitude: remaining[indexB].latitude, longitude: remaining[indexB].longitude)
                return locCurrent.distance(from: locA) < locCurrent.distance(from: locB)
            }) {
                var nextStop = remaining.remove(at: nearestIndex)
                nextStop.orderIndex = orderCounter
                sorted.append(nextStop)
                
                current = nextStop // 移動腳步
                orderCounter += 1
            }
        }
        
        return sorted
    }
    
    private func cleanJsonString(_ input: String) -> String? {
        // 1. 嘗試找到最外層的陣列方括號
        guard let start = input.firstIndex(of: "["),
              let end = input.lastIndex(of: "]") else {
            return nil
        }
        
        let jsonContent = String(input[start...end])
        return jsonContent
    }
    
    // 🚀 更新備用數據，避免一直出現京都
    private func generateMockJSON(for destination: String, days: Int) -> String {
        // 提供一個針對該目的地的佔位符，這樣使用者知道 app 有在運作，但 AI 可能失敗了
        // 這裡我們生成比較通用的景點，讓 Google Places 去找該城市實際上最熱門的地方
        return """
        [
          { "keyword": "\(destination) 景點", "type": "Sightseeing", "reason": "熱門景點" },
          { "keyword": "\(destination) 美食", "type": "Food", "reason": "當地美食" },
          { "keyword": "\(destination) 博物館", "type": "Sightseeing", "reason": "文化探索" }
        ]
        """
    }
}
