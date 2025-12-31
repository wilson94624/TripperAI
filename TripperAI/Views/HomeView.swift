//
//  HomeView.swift
//  TripperAI
//
//  Created by 劉耀升 on 2025/12/19.
//

import SwiftUI
import TipKit

struct HomeView: View {
    @State private var viewModel = TripViewModel()
    @State private var destination: String = ""
    @State private var interests: String = ""
    @State private var days: Int = 1
    @State private var showTipHelp = false // 控制手動提示顯示
    
    // 建立 Tip 實體
    private let interestsTip = InterestsTip()
    
    var body: some View {
        NavigationStack {
            ZStack {
                // 背景圖片
                Image("travel_background")
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(minWidth: 0, maxWidth: .infinity)
                    .ignoresSafeArea()
                    .overlay(Color.black.opacity(0.2)) // 增加暗色遮罩提升對比
                
                VStack(spacing: 0) {
                    // Header
                    VStack(spacing: 8) {
                        Image(systemName: "paperplane.fill")
                            .font(.system(size: 50))
                            .foregroundStyle(.white)
                            .shadow(radius: 4)
                        
                        Text("Tripper AI")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .shadow(radius: 4)
                        
                        Text("AI 專屬行程規劃師")
                            .font(.headline)
                            .foregroundStyle(.white.opacity(0.9))
                            .shadow(radius: 2)
                    }
                    .padding(.top, 60)
                    .padding(.bottom, 40)
                    
                    // 主要輸入卡片
                    VStack(alignment: .leading, spacing: 20) {
                        // 1. 目的地
                        VStack(alignment: .leading, spacing: 8) {
                            Text("目的地")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundStyle(.secondary)
                            
                            TextField("例如：東京、巴黎...", text: $destination)
                                .padding()
                                .background(Color.white)
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                                )
                        }
                        
                        // 2. 旅遊偏好
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("旅遊風格")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.secondary)
                                
                                Button(action: {
                                    showTipHelp.toggle()
                                }) {
                                    Image(systemName: "questionmark.circle.fill")
                                        .foregroundStyle(.blue.opacity(0.6))
                                }
                                .popoverTip(interestsTip, arrowEdge: .bottom) // TipKit 自動提示
                                .popover(isPresented: $showTipHelp) { // 手動點擊顯示
                                    VStack(alignment: .leading, spacing: 16) {
                                        HStack(spacing: 12) {
                                            Image(systemName: "lightbulb.fill")
                                                .font(.title2)
                                                .foregroundStyle(.yellow)
                                                .frame(width: 40, height: 40)
                                                .background(Circle().fill(Color.yellow.opacity(0.1)))
                                            
                                            Text("告訴 AI 你的喜好")
                                                .font(.headline)
                                        }
                                        
                                        Text("試著輸入具體的關鍵字，例如：\n「喜歡古蹟」、「想吃海鮮」、「親子同遊」\n\n這樣 AI 才能為您打造最合適的行程！")
                                            .font(.body)
                                            .lineSpacing(4)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    .padding(24)
                                    .frame(width: 300)
                                    .presentationCompactAdaptation(.popover)
                                }
                            }
                            
                            TextField("例如：美食、古蹟、購物...", text: $interests)
                                .padding()
                                .background(Color.white)
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                                )
                        }
                        
                        // 3. 天數
                        VStack(alignment: .leading, spacing: 8) {
                            Text("天數")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundStyle(.secondary)
                            
                            HStack {
                                Text("\(days) 天")
                                    .font(.body)
                                    .fontWeight(.medium)
                                    .foregroundStyle(.primary)
                                
                                Spacer()
                                
                                Stepper(value: $days, in: 1...5) {
                                    EmptyView()
                                }
                                .labelsHidden()
                            }
                            .padding()
                            .background(Color.white)
                            .cornerRadius(12)
                        }
                        
                        Spacer().frame(height: 10)
                        
                        // 按鈕
                        if viewModel.isLoading {
                            HStack {
                                Spacer()
                                ProgressView()
                                    .padding(.trailing, 10)
                                Text("規劃中...")
                                    .foregroundStyle(.blue)
                                Spacer()
                            }
                        } else {
                            Button(action: {
                                Task {
                                    await viewModel.planTrip(destination: destination, days: days, interests: interests)
                                }
                            }) {
                                Text("開始規劃")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(
                                        LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing)
                                    )
                                    .cornerRadius(16)
                                    .shadow(radius: 3)
                            }
                            .disabled(destination.isEmpty)
                            .opacity(destination.isEmpty ? 0.6 : 1)
                        }
                        
                        if let error = viewModel.errorMessage {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.red)
                                .padding(.top, 4)
                        }
                    }
                    .padding(24)
                    .background(.ultraThinMaterial) // 毛玻璃效果
                    .cornerRadius(24)
                    .shadow(color: .black.opacity(0.15), radius: 20, x: 0, y: 10)
                    .padding(.horizontal, 20)
                    
                    Spacer()
                }
            }
            .navigationTitle("旅遊規劃")
            .navigationBarHidden(true)
            .sheet(isPresented: $viewModel.showResult) {
                if let trip = viewModel.generatedTrip {
                    NavigationStack {
                        TripResultView(trip: trip)
                    }
                }
            }
        }
    }
}

#Preview {
    HomeView()
}
