//
//  SplashView.swift
//  Uniprep
//
//  Created by Auto on 2026/1/14.
//  启动动画 - Logo 线条绘制动画
//

import SwiftUI

/// 启动动画视图
struct SplashView: View {
    @State private var lineDrawingProgress: CGFloat = 0.0
    @State private var fillOpacity: Double = 0.0
    @State private var particlesOpacity: Double = 0.0
    @State private var showParticles = false
    @EnvironmentObject private var themeManager: ThemeManager
    
    let onComplete: () -> Void
    
    var body: some View {
        ZStack {
            // 极光渐变背景
            AuroraBackground()
            
            // 微弱流动粒子（提升质感）
            FloatingParticles()
            
            // Logo 动画
            VStack(spacing: 20) {
                // Logo 图形 - 书本 + 火箭的组合
                ZStack {
                    // 书本线条
                    BookIcon(progress: lineDrawingProgress)
                        .stroke(
                            themeManager.selectedStyle.previewGradient,
                            style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
                        )
                        .frame(width: 100, height: 100)
                    
                    // 填充效果
                    BookIcon(progress: 1.0)
                        .fill(themeManager.selectedStyle.previewGradient)
                        .frame(width: 100, height: 100)
                        .opacity(fillOpacity)
                    
                    // 粒子效果
                    if showParticles {
                        ForEach(0..<8, id: \.self) { index in
                            ParticleView(index: index)
                                .opacity(particlesOpacity)
                        }
                    }
                }
                .frame(width: 120, height: 120)
                
                // App 名称
                Text("Uniprep")
                    .font(DesignSystem.Typography.largeTitle(weight: .bold))
                    .foregroundStyle(themeManager.selectedStyle.previewGradient)
                    .opacity(fillOpacity)
                
                Text("备考规划助手")
                    .font(DesignSystem.Typography.body())
                    .foregroundColor(.white.opacity(0.7))
                    .opacity(fillOpacity)
            }
        }
        .ignoresSafeArea()
        .onAppear {
            startAnimation()
        }
    }
    
    private func startAnimation() {
        // 第一阶段：线条绘制 (0-1.5s)
        withAnimation(.easeInOut(duration: 1.5)) {
            lineDrawingProgress = 1.0
        }
        
        // 第二阶段：填充颜色 (1.5-2.0s)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation(.easeIn(duration: 0.5)) {
                fillOpacity = 1.0
            }
        }
        
        // 第三阶段：粒子汇聚 (2.0-2.5s)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            showParticles = true
            withAnimation(.easeOut(duration: 0.5)) {
                particlesOpacity = 1.0
            }
        }
        
        // 第四阶段：完成并切换 (2.8s)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) {
            withAnimation(.easeOut(duration: 0.3)) {
                particlesOpacity = 0.0
            }
            // 切换到主界面
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                onComplete()
            }
        }
    }
}

/// 极光渐变背景
struct AuroraBackground: View {
    @State private var animateGradient = false
    @EnvironmentObject private var themeManager: ThemeManager
    
    var body: some View {
        LinearGradient(
            colors: [
                Color(red: 0.06, green: 0.07, blue: 0.12), // 深蓝黑
                Color(red: 0.12, green: 0.08, blue: 0.20), // 暗紫
                Color(red: 0.10, green: 0.14, blue: 0.28), // 深靛蓝
                DesignSystem.Colors.electricBlue.opacity(0.25),
                DesignSystem.Colors.mint.opacity(0.18)
            ],
            startPoint: animateGradient ? .topLeading : .bottomLeading,
            endPoint: animateGradient ? .bottomTrailing : .topTrailing
        )
        .ignoresSafeArea()
        .overlay(themeManager.selectedStyle.previewGradient.opacity(0.12))
        .onAppear {
            withAnimation(.easeInOut(duration: 3.0).repeatForever(autoreverses: true)) {
                animateGradient.toggle()
            }
        }
    }
}

/// 缓慢漂浮的微粒
struct FloatingParticles: View {
    @State private var animate = false
    
    var body: some View {
        ZStack {
            ForEach(0..<10, id: \.self) { index in
                Circle()
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 6 + CGFloat(index % 3) * 3, height: 6 + CGFloat(index % 3) * 3)
                    .blur(radius: 1.5)
                    .offset(
                        x: animate ? CGFloat(arc4random_uniform(140)) - 70 : CGFloat(arc4random_uniform(140)) - 70,
                        y: animate ? CGFloat(arc4random_uniform(200)) - 100 : CGFloat(arc4random_uniform(200)) - 100
                    )
                    .animation(.easeInOut(duration: 6 + Double(index % 4)).repeatForever(autoreverses: true), value: animate)
            }
        }
        .onAppear {
            animate.toggle()
        }
        .allowsHitTesting(false)
    }
}

/// 书本图标形状
struct BookIcon: Shape {
    var progress: CGFloat
    
    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let width = rect.width
        let height = rect.height
        
        // 书本外框
        path.move(to: CGPoint(x: width * 0.2, y: height * 0.15))
        path.addLine(to: CGPoint(x: width * 0.2, y: height * 0.85))
        path.addLine(to: CGPoint(x: width * 0.8, y: height * 0.85))
        path.addLine(to: CGPoint(x: width * 0.8, y: height * 0.15))
        path.addLine(to: CGPoint(x: width * 0.2, y: height * 0.15))
        
        // 书脊
        path.move(to: CGPoint(x: width * 0.5, y: height * 0.15))
        path.addLine(to: CGPoint(x: width * 0.5, y: height * 0.85))
        
        // 火箭形状（在书本上方）
        path.move(to: CGPoint(x: width * 0.5, y: height * 0.05))
        path.addLine(to: CGPoint(x: width * 0.45, y: height * 0.2))
        path.addLine(to: CGPoint(x: width * 0.55, y: height * 0.2))
        path.addLine(to: CGPoint(x: width * 0.5, y: height * 0.05))
        
        return path.trimmedPath(from: 0, to: progress)
    }
}

/// 粒子视图
struct ParticleView: View {
    let index: Int
    @State private var offset: CGFloat = 0
    
    var body: some View {
        Circle()
            .fill(DesignSystem.Colors.primaryGradient)
            .frame(width: 6, height: 6)
            .offset(x: cos(Double(index) * .pi / 4) * offset,
                    y: sin(Double(index) * .pi / 4) * offset)
            .onAppear {
                withAnimation(.easeOut(duration: 0.5)) {
                    offset = 60
                }
                
                // 粒子汇聚回来
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    withAnimation(.easeIn(duration: 0.3)) {
                        offset = 0
                    }
                }
            }
    }
}

#Preview {
    SplashView {
        print("Animation completed")
    }
}
