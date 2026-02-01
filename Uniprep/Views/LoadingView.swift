//
//  LoadingView.swift
//  Uniprep
//
//  Created by Auto on 2026/1/14.
//

import SwiftUI

/// 应用启动加载视图
struct LoadingView: View {
    @State private var isAnimating = false
    
    var body: some View {
        ZStack {
            // 渐变背景
            LinearGradient(
                colors: [Color.blue.opacity(0.3), Color.purple.opacity(0.3)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 24) {
                // Logo 图标
                Image(systemName: "book.closed.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.blue, .purple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .scaleEffect(isAnimating ? 1.1 : 1.0)
                    .animation(
                        .easeInOut(duration: 1.0)
                        .repeatForever(autoreverses: true),
                        value: isAnimating
                    )
                
                // 应用名称
                Text("Uniprep")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(.primary)
                
                Text("备考规划助手")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                // 加载指示器
                ProgressView()
                    .scaleEffect(1.2)
                    .padding(.top, 20)
            }
        }
        .onAppear {
            isAnimating = true
        }
    }
}

#Preview {
    LoadingView()
}
