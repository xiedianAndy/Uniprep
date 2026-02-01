//
//  DesignSystem.swift
//  Uniprep
//
//  Created by Auto on 2026/1/14.
//  设计系统 - 全局设计规范
//

import SwiftUI

/// 🎨 设计系统 - 软科技美学 (Soft Tech)
enum DesignSystem {
    
    // MARK: - 配色方案 (Color Scheme)
    
    /// 主色调 - 电光蓝到薄荷绿的渐变
    struct Colors {
        /// 电光蓝 (Electric Blue) - 主色调
        static let electricBlue = Color(red: 0.0, green: 0.71, blue: 1.0) // #00B5FF
        
        /// 薄荷绿 (Mint) - 辅助色
        static let mint = Color(red: 0.4, green: 0.98, blue: 0.6) // #66FA99
        
        /// 深空灰 (Deep Space Gray) - 背景色
        static let deepSpaceGray = Color(red: 0.08, green: 0.09, blue: 0.12) // #141619
        
        /// 纯黑 (Pure Black) - 深色模式背景
        static let pureBlack = Color.black
        
        /// 卡片背景 (Card Background) - 半透明玻璃效果
        static let cardBackground = Color.white.opacity(0.05)
        
        /// 边框光晕 (Border Glow)
        static let borderGlow = Color.white.opacity(0.1)
        
        /// 成功绿 (Success Green)
        static let successGreen = Color(red: 0.2, green: 0.95, blue: 0.4) // #33F266
        
        /// 警告橙 (Warning Orange)
        static let warningOrange = Color(red: 1.0, green: 0.6, blue: 0.0) // #FF9900
        
        /// 错误红 (Error Red)
        static let errorRed = Color(red: 1.0, green: 0.27, blue: 0.27) // #FF4545
        
        /// 主渐变 (Primary Gradient)
        static let primaryGradient = LinearGradient(
            colors: [electricBlue, mint],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        
        /// 背景渐变 (Background Gradient)
        static let backgroundGradient = LinearGradient(
            colors: [deepSpaceGray, pureBlack],
            startPoint: .top,
            endPoint: .bottom
        )
        
        /// 聊天背景渐变（浅蓝 + 微紫）
        static let chatBackgroundGradient = LinearGradient(
            colors: [
                Color(red: 0.90, green: 0.96, blue: 1.00),
                Color(red: 0.94, green: 0.93, blue: 1.00)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        /// 用户气泡渐变（深蓝 -> 紫）
        static let userBubbleGradient = LinearGradient(
            colors: [
                Color(red: 0.12, green: 0.35, blue: 0.85).opacity(0.85),
                Color(red: 0.45, green: 0.20, blue: 0.75).opacity(0.85)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        /// AI 气泡边框（极细描边）
        static let aiBubbleBorder = Color.white.opacity(0.35)
        
        /// 阶段颜色
        static let phaseBasic = Color.blue
        static let phaseAdvanced = Color.orange
        static let phaseFinal = Color.red
    }
    
    // MARK: - 字体系统 (Typography)
    
    struct Typography {
        /// 大标题 - 圆润无衬线
        static func largeTitle(weight: Font.Weight = .bold) -> Font {
            .system(size: 34, weight: weight, design: .rounded)
        }
        
        /// 标题 1
        static func title1(weight: Font.Weight = .bold) -> Font {
            .system(size: 28, weight: weight, design: .rounded)
        }
        
        /// 标题 2
        static func title2(weight: Font.Weight = .semibold) -> Font {
            .system(size: 22, weight: weight, design: .rounded)
        }
        
        /// 标题 3
        static func title3(weight: Font.Weight = .semibold) -> Font {
            .system(size: 20, weight: weight, design: .rounded)
        }
        
        /// 正文
        static func body(weight: Font.Weight = .regular) -> Font {
            .system(size: 17, weight: weight, design: .rounded)
        }
        
        /// 小字
        static func caption(weight: Font.Weight = .regular) -> Font {
            .system(size: 13, weight: weight, design: .rounded)
        }
        
        /// 等宽数字 - 用于数据/进度百分比
        static func monospaced(size: CGFloat, weight: Font.Weight = .medium) -> Font {
            .system(size: size, weight: weight, design: .monospaced)
        }
    }
    
    // MARK: - 间距系统 (Spacing)
    
    struct Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
    }
    
    // MARK: - 圆角 (Corner Radius)
    
    struct CornerRadius {
        static let small: CGFloat = 8
        static let medium: CGFloat = 12
        static let large: CGFloat = 16
        static let xLarge: CGFloat = 24
    }
    
    // MARK: - 阴影 (Shadows)
    
    struct Shadow {
        static let small = (color: Color.black.opacity(0.1), radius: CGFloat(4), x: CGFloat(0), y: CGFloat(2))
        static let medium = (color: Color.black.opacity(0.15), radius: CGFloat(8), x: CGFloat(0), y: CGFloat(4))
        static let large = (color: Color.black.opacity(0.2), radius: CGFloat(16), x: CGFloat(0), y: CGFloat(8))
        
        /// 呼吸阴影 - 用于悬浮按钮
        static let breathing = (color: Colors.electricBlue.opacity(0.5), radius: CGFloat(20), x: CGFloat(0), y: CGFloat(0))
    }
    
    // MARK: - 动画 (Animations)
    
    struct Animations {
        /// 快速动画 - 0.2s
        static let fast = Animation.easeInOut(duration: 0.2)
        
        /// 标准动画 - 0.3s
        static let standard = Animation.easeInOut(duration: 0.3)
        
        /// 慢速动画 - 0.5s
        static let slow = Animation.easeInOut(duration: 0.5)
        
        /// 弹簧动画
        static let spring = Animation.spring(response: 0.4, dampingFraction: 0.7, blendDuration: 0)
        
        /// 呼吸动画 - 用于悬浮按钮
        static let breathing = Animation.easeInOut(duration: 2.0).repeatForever(autoreverses: true)
    }
}

// MARK: - 可复用组件

/// 玻璃拟态卡片 (Glassmorphism Card)
struct GlassCard<Content: View>: View {
    let content: Content
    
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    
    var body: some View {
        content
            .background(
                RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.medium)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.medium)
                            .stroke(DesignSystem.Colors.borderGlow, lineWidth: 1)
                    )
            )
            .shadow(
                color: DesignSystem.Shadow.medium.color,
                radius: DesignSystem.Shadow.medium.radius,
                x: DesignSystem.Shadow.medium.x,
                y: DesignSystem.Shadow.medium.y
            )
    }
}

/// 渐变按钮
struct GradientButton: View {
    let title: String
    let icon: String?
    let action: () -> Void
    
    init(title: String, icon: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(DesignSystem.Typography.body(weight: .semibold))
                }
                Text(title)
                    .font(DesignSystem.Typography.body(weight: .semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, DesignSystem.Spacing.md)
            .background(DesignSystem.Colors.primaryGradient)
            .cornerRadius(DesignSystem.CornerRadius.medium)
        }
    }
}

/// 环形进度指示器（DesignSystem 专用，避免与业务页面里的同名组件冲突）
struct DSProgressRingView: View {
    let progress: Double // 0.0 ~ 1.0
    let lineWidth: CGFloat
    let size: CGFloat
    
    init(progress: Double, lineWidth: CGFloat = 12, size: CGFloat = 120) {
        self.progress = progress
        self.lineWidth = lineWidth
        self.size = size
    }
    
    var body: some View {
        ZStack {
            // 背景圆环
            Circle()
                .stroke(
                    DesignSystem.Colors.borderGlow,
                    lineWidth: lineWidth
                )
            
            // 进度圆环
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    DesignSystem.Colors.primaryGradient,
                    style: StrokeStyle(
                        lineWidth: lineWidth,
                        lineCap: .round
                    )
                )
                .rotationEffect(.degrees(-90))
                .animation(DesignSystem.Animations.spring, value: progress)
            
            // 中间文字
            VStack(spacing: 4) {
                Text("\(Int(progress * 100))%")
                    .font(DesignSystem.Typography.monospaced(size: 28, weight: .bold))
                    .foregroundStyle(DesignSystem.Colors.primaryGradient)
                
                Text("完成度")
                    .font(DesignSystem.Typography.caption())
                    .foregroundColor(.secondary)
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - View Extensions

extension View {
    /// 应用玻璃拟态卡片样式
    func glassCard(padding: CGFloat = 16) -> some View {
        self.padding(padding)
            .background(
                RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.medium)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.medium)
                            .stroke(DesignSystem.Colors.borderGlow, lineWidth: 1)
                    )
            )
            .shadow(
                color: DesignSystem.Shadow.medium.color,
                radius: DesignSystem.Shadow.medium.radius,
                x: DesignSystem.Shadow.medium.x,
                y: DesignSystem.Shadow.medium.y
            )
    }
    
    /// 添加触觉反馈
    func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) -> some View {
        self.onTapGesture {
            let generator = UIImpactFeedbackGenerator(style: style)
            generator.impactOccurred()
        }
    }
}

// MARK: - Chat Background Components

/// 极细网格背景（聊天页专用）
struct MeshGridBackground: View {
    var lineColor: Color = Color.white.opacity(0.08)
    var spacing: CGFloat = 24
    
    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            Canvas { context, _ in
                var path = Path()
                var x: CGFloat = 0
                while x <= size.width {
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: size.height))
                    x += spacing
                }
                var y: CGFloat = 0
                while y <= size.height {
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                    y += spacing
                }
                context.stroke(path, with: .color(lineColor), lineWidth: 0.5)
            }
        }
        .allowsHitTesting(false)
    }
}
