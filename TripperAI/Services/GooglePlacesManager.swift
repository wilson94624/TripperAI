import Foundation
import CoreLocation

struct GooglePlace: Codable, Identifiable {
    let id: String
    let displayName: DisplayName
    let location: LocationInfo
    let rating: Double?
    let userRatingCount: Int?
    let primaryType: String? // 新增：用來過濾是不是飯店
    let formattedAddress: String? // 新增：拿完整地址
    
    struct DisplayName: Codable {
        let text: String
        let languageCode: String?
    }
    struct LocationInfo: Codable {
        let latitude: Double
        let longitude: Double
    }
    
    func toTripStop(type: String, order: Int, comment: String) -> TripStop {
        return TripStop(
            name: displayName.text,
            type: type,
            latitude: location.latitude,
            longitude: location.longitude,
            address: formattedAddress ?? "",
            googleRating: rating ?? 0.0,
            userRatingsTotal: userRatingCount ?? 0,
            comment: comment,
            orderIndex: order
        )
    }
}

class GooglePlacesManager {
    static let shared = GooglePlacesManager()
    
    // ⚠️ 記得確認你的 API Key 沒變
    private let apiKey = "AIzaSyC_xTvILkZtolzP6y5wy65ZFD6otE_7yJg"
    
    private init() {}
    
    // 改良版搜尋：加入地區限制 + 類別過濾 + 排序邏輯
    func searchPlaces(keyword: String, location: CLLocationCoordinate2D, regionName: String) async -> [GooglePlace] {
        // 技巧：關鍵字強制加上地名 (例如 "拉麵" -> "京都車站 拉麵") 避免跑到九州
        let strictKeyword = "\(regionName) \(keyword)"
        
        let urlString = "https://places.googleapis.com/v1/places:searchText"
        guard let url = URL(string: urlString) else { return [] }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue(apiKey, forHTTPHeaderField: "X-Goog-Api-Key")
        // 多要在 field mask 裡拿 primaryType 和 formattedAddress
        request.addValue("places.id,places.displayName,places.location,places.rating,places.userRatingCount,places.primaryType,places.formattedAddress", forHTTPHeaderField: "X-Goog-FieldMask")
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "textQuery": strictKeyword,
            "languageCode": "zh-TW", // 強制繁體中文
            "minRating": 3.8,        // 過濾掉太爛的店
            "locationBias": [        // 優先搜尋座標附近 3公里
                "circle": [
                    "center": [
                        "latitude": location.latitude,
                        "longitude": location.longitude
                    ],
                    "radius": 3000.0
                ]
            ]
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (data, _) = try await URLSession.shared.data(for: request)
            
            struct SearchResponse: Codable {
                let places: [GooglePlace]?
            }
            
            let decodedResponse = try JSONDecoder().decode(SearchResponse.self, from: data)
            let places = decodedResponse.places ?? []
            
            // --- 關鍵過濾邏輯 ---
            let filtered = places.filter { place in
                // 1. 排除飯店/住宿 (Lodging)
                let type = place.primaryType?.lowercased() ?? ""
                let isHotel = type.contains("hotel") || type.contains("lodging") || type.contains("accommodation")
                
                // 2. 排除沒什麼人評價的店 (避免 5.0 星但只有 2 人評分)
                let reviewCount = place.userRatingCount ?? 0
                let isPopular = reviewCount >= 50 // 至少要有 50 則評論
                
                return !isHotel && isPopular
            }
            
            // 3. 排序：評分高且評論數多優先 (簡單加權算法)
            return filtered.sorted {
                let score1 = ($0.rating ?? 0) * log(Double($0.userRatingCount ?? 1))
                let score2 = ($1.rating ?? 0) * log(Double($1.userRatingCount ?? 1))
                return score1 > score2
            }
            
        } catch {
            print("Google API Error: \(error)")
            return []
        }
    }
}
