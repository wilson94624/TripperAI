//
//  AIModels.swift
//  TripperAI
//
//  Created by 劉耀升 on 2025/12/19.
//

import Foundation
import FoundationModels // 👈 引入蘋果的 AI 框架

// 定義我們希望 AI 生成的關鍵字結構
// @Generable 會自動幫我們產生讓 AI 理解的描述
@Generable
struct TripKeywords {
    @Guide(description: "搜尋早上適合去的景點關鍵字，如神社、市場")
    let morning: String
    
    @Guide(description: "搜尋午餐適合的餐廳關鍵字")
    let lunch: String
    
    @Guide(description: "搜尋下午適合的觀光或購物關鍵字")
    let afternoon: String
    
    @Guide(description: "搜尋晚餐適合的餐廳或居酒屋關鍵字")
    let dinner: String
}
