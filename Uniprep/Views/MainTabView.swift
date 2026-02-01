//
//  MainTabView.swift
//  Uniprep
//
//  Created by Auto on 2026/1/14.
//  主导航框架 - 自定义 TabBar
//

import SwiftUI
import UIKit
import PhotosUI

/// 主导航视图 - 底部 Tab 导航
struct MainTabView: View {
    @StateObject private var viewModel = ExamPlanViewModel()
    @EnvironmentObject var appStateManager: AppStateManager
    @EnvironmentObject var authService: AuthService
    
    @State private var selectedTab: TabItem = .dashboard
    @State private var showCreatePlan = false
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // 主内容区域
            TabContentView(selectedTab: selectedTab, viewModel: viewModel)
                .environmentObject(appStateManager)
                .environmentObject(authService)
            
            // 自定义 TabBar
            CustomTabBar(
                selectedTab: $selectedTab,
                onCenterTap: {
                    showCreatePlan = true
                }
            )
            .padding(.bottom, 0) // 适配 Home Indicator
        }
        .ignoresSafeArea(edges: .bottom)
        .sheet(isPresented: $showCreatePlan) {
            MultiStepPlanView(viewModel: viewModel)
        }
    }
}

/// Tab 项目枚举
enum TabItem: String, CaseIterable {
    case dashboard = "仪表盘"
    case focus = "专注空间"
    case create = "添加" // 中间的大按钮
    case discovery = "发现"
    case profile = "账户"
    
    var icon: String {
        switch self {
        case .dashboard:
            return "chart.bar.doc.horizontal.fill"
        case .focus:
            return "brain.head.profile"
        case .create:
            return "plus.circle.fill"
        case .discovery:
            return "safari.fill"
        case .profile:
            return "person.crop.circle.fill"
        }
    }
}

/// Tab 内容视图
struct TabContentView: View {
    let selectedTab: TabItem
    @ObservedObject var viewModel: ExamPlanViewModel
    @EnvironmentObject private var themeManager: ThemeManager
    
    var body: some View {
        Group {
            switch selectedTab {
            case .dashboard:
                DashboardTabView(viewModel: viewModel)
                
            case .focus:
                FocusSpaceView()
                    .environmentObject(viewModel)
                
            case .create:
                EmptyView() // 中间按钮不需要对应的页面
                
            case .discovery:
                DiscoveryView()
                
            case .profile:
                ProfileTabView()
            }
        }
        .transition(.opacity)
        .background(themeManager.selectedStyle.previewGradient.opacity(0.04).ignoresSafeArea())
    }
}

/// 自定义 TabBar
struct CustomTabBar: View {
    @Binding var selectedTab: TabItem
    let onCenterTap: () -> Void
    
    @State private var breathingScale: CGFloat = 1.0
    @Namespace private var tabAnimation
    @EnvironmentObject private var themeManager: ThemeManager
    
    var body: some View {
        HStack(spacing: 0) {
            // 左侧两个 Tab
            TabBarButton(tab: .dashboard, selectedTab: $selectedTab, namespace: tabAnimation)
            TabBarButton(tab: .focus, selectedTab: $selectedTab, namespace: tabAnimation)
            
            // 中间大按钮
            Button(action: onCenterTap) {
                ZStack {
                    // 呼吸阴影
                    Circle()
                        .fill(themeManager.selectedStyle.previewGradient)
                        .frame(width: 56, height: 56)
                        .blur(radius: 10)
                        .opacity(0.6)
                        .scaleEffect(breathingScale)
                    
                    // 主按钮
                    Circle()
                        .fill(themeManager.selectedStyle.previewGradient)
                        .frame(width: 56, height: 56)
                        .overlay(
                            Image(systemName: "plus")
                                .font(.system(size: 28, weight: .semibold))
                                .foregroundColor(.white)
                        )
                        .shadow(
                            color: DesignSystem.Shadow.large.color,
                            radius: DesignSystem.Shadow.large.radius,
                            x: DesignSystem.Shadow.large.x,
                            y: DesignSystem.Shadow.large.y
                        )
                }
                .offset(y: -20) // 向上突出
            }
            .frame(maxWidth: .infinity)
            .onAppear {
                withAnimation(DesignSystem.Animations.breathing) {
                    breathingScale = 1.15
                }
            }
            
            // 右侧两个 Tab
            TabBarButton(tab: .discovery, selectedTab: $selectedTab, namespace: tabAnimation)
            TabBarButton(tab: .profile, selectedTab: $selectedTab, namespace: tabAnimation)
        }
        .frame(height: 70)
        .background(
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(
                    Rectangle()
                        .stroke(DesignSystem.Colors.borderGlow, lineWidth: 0.5)
                        .frame(height: 1),
                    alignment: .top
                )
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

/// TabBar 按钮
struct TabBarButton: View {
    let tab: TabItem
    @Binding var selectedTab: TabItem
    let namespace: Namespace.ID
    @EnvironmentObject private var themeManager: ThemeManager
    
    var isSelected: Bool {
        selectedTab == tab
    }
    
    var body: some View {
        Button(action: {
            withAnimation(DesignSystem.Animations.spring) {
                selectedTab = tab
            }
            
            // 触觉反馈
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
        }) {
            VStack(spacing: 4) {
                Image(systemName: tab.icon)
                    .font(.system(size: 24))
                    .foregroundStyle(
                        isSelected ? themeManager.selectedStyle.previewGradient : LinearGradient(
                            colors: [.gray],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .scaleEffect(isSelected ? 1.1 : 1.0)
                
                Text(tab.rawValue)
                    .font(DesignSystem.Typography.caption(weight: .medium))
                    .foregroundColor(isSelected ? DesignSystem.Colors.electricBlue : .gray)
                
                // 选中指示器
                if isSelected {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(themeManager.selectedStyle.previewGradient)
                        .frame(width: 20, height: 3)
                        .matchedGeometryEffect(id: "selected_indicator", in: namespace)
                } else {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.clear)
                        .frame(width: 20, height: 3)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .animation(DesignSystem.Animations.spring, value: isSelected)
    }
}

// MARK: - Tab 页面实现

/// 仪表盘 Tab
struct DashboardTabView: View {
    @ObservedObject var viewModel: ExamPlanViewModel
    
    var body: some View {
        NavigationStack {
            EnhancedDashboardView(viewModel: viewModel)
                .navigationTitle("仪表盘")
                .navigationBarTitleDisplayMode(.large)
        }
    }
}

/// 专注空间 Tab（沉浸式番茄钟）
struct FocusSpaceView: View {
    @EnvironmentObject private var themeManager: ThemeManager
    @EnvironmentObject private var viewModel: ExamPlanViewModel
    @StateObject private var audioManager = AmbientAudioManager()
    @StateObject private var focusStore = FocusSessionViewModel()

    @State private var isTimerRunning = false
    @State private var selectedMinutes = 25
    @State private var remainingSeconds = 25 * 60
    @State private var timer: Timer?

    @State private var selectedTaskIndex: Int = 0
    @State private var customTask = ""

    @State private var selectedBackground: FocusBackground = .studyRoom
    @State private var selectedBackgroundPhoto: PhotosPickerItem?
    @AppStorage("focus_custom_bg_path") private var customBackgroundPath: String = ""
    @State private var selectedSound: AmbientSoundOption = .whiteNoise
    @State private var soundOn = false
    
    /// 获取当前阶段的任务列表（加上自定义选项）
    private var focusTasks: [String] {
        var tasks = viewModel.getTodayTasks()
        if tasks.isEmpty {
            // 如果没有计划任务，提供默认选项
            tasks = ["背单词", "刷题", "听力练习", "阅读理解"]
        }
        tasks.append("自定义")
        return tasks
    }
    
    /// 当前选中的任务名称
    private var selectedTaskName: String {
        guard selectedTaskIndex < focusTasks.count else { return "专注" }
        let task = focusTasks[selectedTaskIndex]
        if task == "自定义" {
            let trimmed = customTask.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "自定义专注" : trimmed
        }
        return task
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                FocusBackgroundView(option: selectedBackground)
                    .ignoresSafeArea()
                
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 20) {
                        // 顶部间距
                        Spacer(minLength: 8)
                        
                        // 任务选择区域
                        focusHeaderSection
                        
                        // 计时器区域（居中突出）
                        timerSection
                            .padding(.vertical, 8)
                        
                        // 控制按钮（紧贴计时器）
                        controlSection
                            .padding(.top, -8)
                        
                        // 时长设置
                        durationSection
                        
                        // 环境设置（环境音 + 背景图）
                        environmentSection
                        
                        // 最近记录（如果有）
                        if !focusStore.sessions.isEmpty {
                            recentSection
                        }
                        
                        // 底部安全间距
                        Spacer(minLength: 100)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                }
            }
            .navigationTitle("专注空间")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink {
                        FocusReportView(viewModel: focusStore)
                    } label: {
                        Label("专注报告", systemImage: "chart.bar.xaxis")
                    }
                }
            }
            .onDisappear {
                audioManager.stop()
            }
            .onChange(of: selectedBackgroundPhoto) { _, newValue in
                guard let newValue else { return }
                Task {
                    await handleBackgroundPhoto(newValue)
                }
            }
        }
    }

    private var progress: Double {
        let total = max(1, selectedMinutes * 60)
        return Double(remainingSeconds) / Double(total)
    }

    private func setMinutes(_ minutes: Int) {
        guard !isTimerRunning else { return }
        selectedMinutes = max(5, min(120, minutes))
        remainingSeconds = selectedMinutes * 60
    }
    
    private func toggleTimer() {
        isTimerRunning.toggle()
        if isTimerRunning {
            startTimer()
        } else {
            stopTimer()
        }
    }
    
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if remainingSeconds > 0 {
                remainingSeconds -= 1
            } else {
                stopTimer()
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(.success)
                focusStore.addSession(durationMinutes: selectedMinutes, focusItem: focusItemName)
            }
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
        isTimerRunning = false
    }
    
    private func resetTimer() {
        stopTimer()
        remainingSeconds = selectedMinutes * 60
    }
    
    private var focusItemName: String {
        return selectedTaskName
    }

    private func timeString(_ seconds: Int) -> String {
        let minutes = seconds / 60
        let remainder = seconds % 60
        return String(format: "%02d:%02d", minutes, remainder)
    }

    // MARK: - Subviews

    private var focusHeaderSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("你在专注什么？")
                    .font(DesignSystem.Typography.body(weight: .semibold))
                    .foregroundColor(.primary)
                
                Spacer()
                
                if viewModel.getCurrentPhase() != nil {
                    Text("来自当前阶段任务")
                        .font(DesignSystem.Typography.caption())
                        .foregroundColor(.secondary)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(focusTasks.enumerated()), id: \.offset) { index, task in
                        FocusChip(
                            title: task,
                            isSelected: selectedTaskIndex == index
                        ) {
                            selectedTaskIndex = index
                        }
                    }
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 2)
            }

            if selectedTaskIndex == focusTasks.count - 1 { // 最后一个是"自定义"
                TextField("输入你的专注内容", text: $customTask)
                    .textFieldStyle(.roundedBorder)
                    .padding(.top, 4)
            }
        }
        .glassCard(padding: 14)
    }

    private var timerSection: some View {
        ZStack {
            // 背景圆环
            Circle()
                .stroke(Color.white.opacity(0.15), lineWidth: 12)
                .frame(width: 200, height: 200)
            
            // 进度圆环
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    themeManager.selectedStyle.previewGradient,
                    style: StrokeStyle(lineWidth: 12, lineCap: .round)
                )
                .frame(width: 200, height: 200)
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.6), value: remainingSeconds)

            // 时间显示
            VStack(spacing: 8) {
                Text(timeString(remainingSeconds))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(themeManager.selectedStyle.previewGradient)
                Text(isTimerRunning ? "专注中..." : "准备开始")
                    .font(DesignSystem.Typography.caption(weight: .medium))
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }

    private var durationSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("专注时长")
                .font(DesignSystem.Typography.body(weight: .semibold))
                .foregroundColor(.primary)
            
            // 预设时长按钮
            HStack(spacing: 10) {
                ForEach([15, 25, 45, 60], id: \.self) { minute in
                    Button {
                        setMinutes(minute)
                    } label: {
                        Text("\(minute)min")
                            .font(DesignSystem.Typography.caption(weight: .medium))
                            .foregroundColor(selectedMinutes == minute ? .white : .primary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(selectedMinutes == minute ? 
                                          AnyShapeStyle(themeManager.selectedStyle.previewGradient) : 
                                          AnyShapeStyle(Color.white.opacity(0.6)))
                            )
                    }
                    .disabled(isTimerRunning)
                }
            }

            // 自定义滑块
            VStack(spacing: 8) {
                HStack {
                    Text("自定义")
                        .font(DesignSystem.Typography.caption(weight: .medium))
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(selectedMinutes) 分钟")
                        .font(DesignSystem.Typography.caption(weight: .semibold))
                        .foregroundStyle(themeManager.selectedStyle.previewGradient)
                }
                Slider(
                    value: Binding(
                        get: { Double(selectedMinutes) },
                        set: { setMinutes(Int($0)) }
                    ),
                    in: 5...120,
                    step: 5
                )
                .tint(themeManager.selectedStyle.previewGradient)
                .disabled(isTimerRunning)
            }
        }
        .glassCard(padding: 14)
    }

    private var environmentSection: some View {
        VStack(spacing: 12) {
            // 环境音设置
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("环境音")
                        .font(DesignSystem.Typography.body(weight: .semibold))
                        .foregroundColor(.primary)
                    Spacer()
                    Toggle("", isOn: $soundOn)
                        .labelsHidden()
                        .tint(themeManager.selectedStyle.previewGradient)
                        .onChange(of: soundOn) { _, newValue in
                            if newValue {
                                audioManager.start(option: selectedSound)
                            } else {
                                audioManager.stop()
                            }
                        }
                }
                Picker("环境音", selection: $selectedSound) {
                    ForEach(AmbientSoundOption.allCases, id: \.self) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .disabled(!soundOn)
                .onChange(of: selectedSound) { _, _ in
                    if soundOn {
                        audioManager.start(option: selectedSound)
                    }
                }
            }
            .glassCard(padding: 14)

            // 背景图设置
            VStack(alignment: .leading, spacing: 12) {
                Text("背景图")
                    .font(DesignSystem.Typography.body(weight: .semibold))
                    .foregroundColor(.primary)
                
                Picker("背景图", selection: $selectedBackground) {
                    ForEach(FocusBackground.allCases, id: \.self) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.menu)
                .tint(themeManager.selectedStyle.previewGradient)

                PhotosPicker(selection: $selectedBackgroundPhoto, matching: .images) {
                    HStack(spacing: 8) {
                        Image(systemName: "photo.on.rectangle")
                            .font(.system(size: 16))
                        Text("选择自定义图片")
                            .font(DesignSystem.Typography.caption(weight: .medium))
                    }
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.white.opacity(0.3))
                    )
                }
            }
            .glassCard(padding: 14)
        }
    }

    private var controlSection: some View {
        HStack(spacing: 20) {
            // 播放/暂停按钮
            Button(action: toggleTimer) {
                Image(systemName: isTimerRunning ? "pause.fill" : "play.fill")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 64, height: 64)
                    .background(themeManager.selectedStyle.previewGradient)
                    .clipShape(Circle())
                    .shadow(
                        // 使用固定颜色避免梯度在阴影颜色中的类型推断问题
                        color: Color.black.opacity(0.25),
                        radius: 12,
                        x: 0,
                        y: 4
                    )
            }
            
            // 重置按钮
            Button(action: resetTimer) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(.primary)
                    .frame(width: 56, height: 56)
                    .background(
                        Circle()
                            .fill(Color.white.opacity(0.8))
                    )
                    .overlay(
                        Circle()
                            .stroke(AnyShapeStyle(themeManager.selectedStyle.previewGradient.opacity(0.3)), lineWidth: 1.5)
                    )
            }
            .disabled(isTimerRunning)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("最近专注记录")
                .font(DesignSystem.Typography.body(weight: .semibold))
                .foregroundColor(.primary)
            
            VStack(spacing: 10) {
                ForEach(focusStore.recentSessions(limit: 3)) { session in
                    HStack(spacing: 12) {
                        // 图标
                        Circle()
                            .fill(themeManager.selectedStyle.previewGradient.opacity(0.2))
                            .frame(width: 36, height: 36)
                            .overlay(
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 18))
                                    .foregroundStyle(AnyShapeStyle(themeManager.selectedStyle.previewGradient))
                            )
                        
                        // 内容
                        VStack(alignment: .leading, spacing: 2) {
                            Text(session.focusItem)
                                .font(DesignSystem.Typography.body(weight: .medium))
                                .foregroundColor(.primary)
                            Text(formatSessionDate(session.date))
                                .font(DesignSystem.Typography.caption())
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        // 时长
                        Text("\(session.durationMinutes) 分钟")
                            .font(DesignSystem.Typography.caption(weight: .semibold))
                            .foregroundStyle(themeManager.selectedStyle.previewGradient)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .glassCard(padding: 14)
    }
    
    private func formatSessionDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private func handleBackgroundPhoto(_ item: PhotosPickerItem) async {
        do {
            if let data = try await item.loadTransferable(type: Data.self) {
                let url = try saveCustomBackground(data)
                customBackgroundPath = url.path
                selectedBackground = .custom
            }
        } catch {
            // 静默失败，避免打断专注流程
        }
    }

    private func saveCustomBackground(_ data: Data) throws -> URL {
        let fileURL = FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("focus_custom_bg.jpg")
        try data.write(to: fileURL, options: .atomic)
        return fileURL
    }
}


enum FocusBackground: String, CaseIterable {
    case studyRoom
    case forest
    case starry
    case dawn
    case custom

    var title: String {
        switch self {
        case .studyRoom: return "自习室"
        case .forest: return "森林"
        case .starry: return "星空"
        case .dawn: return "清晨"
        case .custom: return "自选"
        }
    }
}

struct FocusBackgroundView: View {
    let option: FocusBackground
    @AppStorage("focus_custom_bg_path") private var customBackgroundPath: String = ""

    var body: some View {
        ZStack {
            if option == .custom, let uiImage = loadCustomBackground() {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .overlay(Color.white.opacity(0.08))
            } else {
                Image(backgroundName)
                    .resizable()
                    .scaledToFill()
                    .overlay(Color.white.opacity(0.08))
            }
            // 轻量玻璃感
            LinearGradient(
                colors: [Color.white.opacity(0.05), Color.black.opacity(0.08)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    private var backgroundName: String {
        switch option {
        case .studyRoom: return "FocusBackgroundStudyRoom"
        case .forest: return "FocusBackgroundForest"
        case .starry: return "FocusBackgroundStarry"
        case .dawn: return "FocusBackgroundDawn"
        case .custom: return "FocusBackgroundStudyRoom"
        }
    }

    private func loadCustomBackground() -> UIImage? {
        guard !customBackgroundPath.isEmpty else { return nil }
        return UIImage(contentsOfFile: customBackgroundPath)
    }
}

struct BlurOrbs: View {
    let colors: [Color]
    @State private var animate = false

    var body: some View {
        ZStack {
            ForEach(Array(colors.enumerated()), id: \.offset) { index, color in
                Circle()
                    .fill(color)
                    .frame(width: 180, height: 180)
                    .blur(radius: 40)
                    .offset(
                        x: animate ? CGFloat(60 * (index + 1)) : CGFloat(-60 * (index + 1)),
                        y: animate ? CGFloat(-40 * (index + 1)) : CGFloat(40 * (index + 1))
                    )
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 6).repeatForever(autoreverses: true)) {
                animate.toggle()
            }
        }
        .allowsHitTesting(false)
    }
}

struct StarField: View {
    var body: some View {
        GeometryReader { proxy in
            Canvas { context, _ in
                for _ in 0..<80 {
                    let x = Double.random(in: 0...proxy.size.width)
                    let y = Double.random(in: 0...proxy.size.height)
                    let radius = Double.random(in: 0.5...1.6)
                    let rect = CGRect(x: x, y: y, width: radius, height: radius)
                    context.fill(Path(ellipseIn: rect), with: .color(Color.white.opacity(0.7)))
                }
            }
        }
        .allowsHitTesting(false)
    }
}

struct FocusChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    @EnvironmentObject private var themeManager: ThemeManager

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(DesignSystem.Typography.caption(weight: .medium))
                .foregroundColor(isSelected ? .white : .primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(isSelected ? 
                              AnyShapeStyle(themeManager.selectedStyle.previewGradient) : 
                              AnyShapeStyle(Color.white.opacity(0.6)))
                )
        }
        .buttonStyle(.plain)
    }
}

/// 发现/资源 Tab（新功能）
struct DiscoveryView: View {
    @EnvironmentObject private var themeManager: ThemeManager

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // 占位内容
                    ForEach(0..<5) { index in
                        ResourceCard(
                            title: "学习资源 \(index + 1)",
                            description: "这里可以展示外部学习资料或社区动态",
                            icon: "book.fill"
                        )
                    }
                }
                .padding()
            }
            .background(themeManager.selectedStyle.previewGradient.opacity(0.06).ignoresSafeArea())
            .navigationTitle("发现")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

/// 资源卡片
struct ResourceCard: View {
    let title: String
    let description: String
    let icon: String
    @EnvironmentObject private var themeManager: ThemeManager
    
    var body: some View {
        HStack(spacing: 16) {
            // 图标
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundStyle(themeManager.selectedStyle.previewGradient)
                .frame(width: 60, height: 60)
                .background(
                    Circle()
                        .fill(themeManager.selectedStyle.previewGradient.opacity(0.15))
                )
            
            // 文字内容
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(DesignSystem.Typography.body(weight: .semibold))
                    .foregroundColor(.primary)
                
                Text(description)
                    .font(DesignSystem.Typography.caption())
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            
            Spacer()
            
            // 箭头
            Image(systemName: "chevron.right")
                .foregroundColor(.secondary)
        }
        .padding()
        .glassCard()
    .overlay(
        RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.medium)
            .stroke(themeManager.selectedStyle.previewGradient.opacity(0.2), lineWidth: 1)
    )
    }
}

/// 账户 Tab
struct ProfileTabView: View {
    var body: some View {
        NavigationStack {
            UserProfileView()
        }
    }
}

#Preview {
    MainTabView()
        .environmentObject(AppStateManager.shared)
        .environmentObject(AuthService.shared)
}
