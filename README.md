# Uniprep - 专业备考规划软件

一款基于 SwiftUI 的智能备考规划应用，支持多种国际考试，帮助学生科学规划学习时间，追踪备考进度。

## ✨ 核心特性

### 📚 支持的考试类型

#### 🌍 英语语言能力
- IELTS 雅思（学术类/培训类）
- TOEFL iBT 托福
- Duolingo English Test
- PTE Academic
- Cambridge English (FCE/CAE/CPE)

#### 🎓 美国本科升学
- SAT
- ACT

#### 📖 AP 课程（全科目）
完整支持所有 25 门 AP 课程，包括：
- 理科：物理、化学、生物、微积分 AB/BC
- 文科：历史、英语、经济学、心理学
- 计算机科学 A/原理

#### 🌏 国际课程体系
- **A-Level**：数学、物理、化学、经济等 11 门科目
- **IB Diploma**：HL/SL 分级，覆盖 Group 1-6
- **HKDSE**：香港中学文凭考试

#### 🏛️ 研究生及专业入学
- GRE、GMAT
- LSAT（法学院）
- MCAT（医学院）
- DAT（牙医）

#### 📝 其他标准化考试
- GED、EJU（留考）、O-Level

### 🎯 智能功能

#### 多步骤智能表单
1. **考试分类选择** - 直观的图标化分类界面
2. **科目多选** - 支持同时备考多门考试
3. **动态分数设定** - 自动适配不同考试的分数范围
4. **基础评估** - 零基础/有基础/冲刺高分
5. **时间规划** - 自定义每日可投入时长

#### 三阶段学习计划
系统自动将备考期划分为：
- **🔵 基础扫盲（40%）**：核心概念学习、词汇积累
- **🟠 专题突破（35%）**：真题训练、难点攻克
- **🔴 模考冲刺（25%）**：全真模拟、查漏补缺

#### 智能算法
```
每日学习时长 = (标准化分差 × 100 × 基础系数 × 考试数量系数) ÷ 剩余天数
```
- 考虑多重因素：分差、基础水平、考试数量、可用时间
- 动态调整建议，确保目标可达

### 📊 可视化进度追踪

- **圆环进度图** - 完成率一目了然
- **三阶段时间线** - 清晰展示当前所处阶段
- **打卡日历热力图** - 学习连续性可视化
- **学习统计卡片** - 累计时长、完成任务数

### ✅ 增强版打卡

- **任务清单** - 自动生成今日任务，可勾选完成
- **心情记录** - 状态极佳/还不错/一般/有点累
- **快捷时长选择** - 0.5h/1h/1.5h/2h/3h/4h 快速输入
- **学习笔记** - 记录每日心得

## 📁 项目结构

```
Uniprep/
├── Models/
│   ├── ExamConstants.swift         # 考试数据库（8大分类，100+ 科目）
│   └── ExamPlan.swift             # 数据模型（计划、阶段、打卡）
├── ViewModels/
│   └── ExamPlanViewModel.swift    # 状态管理和业务逻辑
├── Views/
│   ├── MultiStepPlanView.swift    # 多步骤表单（5步创建计划）
│   ├── EnhancedDashboardView.swift # 增强版仪表盘
│   ├── EnhancedCheckInView.swift  # 增强版打卡
│   ├── DashboardView.swift        # 基础仪表盘（旧版）
│   ├── CreatePlanView.swift       # 简单表单（旧版）
│   └── CheckInView.swift          # 简单打卡（旧版）
├── ContentView.swift              # 根视图
└── UniprepApp.swift              # 应用入口
```

## 🚀 技术栈

- **框架**: SwiftUI + Combine
- **语言**: Swift 5.9+
- **最低版本**: iOS 16.0+（支持 Layout 协议）
- **架构模式**: MVVM
- **状态管理**: @StateObject + ObservableObject
- **数据持久化**: UserDefaults（JSON 编码）
- **UI 组件**: 
  - Flow Layout（标签流式布局）
  - Circular Progress（圆形进度条）
  - Phase Timeline（阶段时间线）

## 🎨 设计理念

### 色彩系统
- **主色调**: 科技蓝 (#3B82F6)
- **阶段色**:
  - 基础扫盲: 蓝色
  - 专题突破: 橙色
  - 模考冲刺: 红色
- **功能色**:
  - 成功: 绿色
  - 警告: 黄色
  - 错误: 红色

### UI 风格
- **卡片式设计** - 圆角 12-16px，柔和阴影
- **流式布局** - 考试标签自适应换行
- **渐变按钮** - 提升视觉层次感
- **SF Symbols 图标** - 系统原生风格

## 📖 使用指南

### 1. 添加文件到 Xcode

如果新文件未显示在 Xcode 中：

1. 打开 `Uniprep.xcodeproj`
2. 右键项目导航器中的 `Uniprep` 文件夹
3. 选择 "Add Files to Uniprep..."
4. 添加以下文件夹：
   - `Models/` 文件夹（包含所有 .swift 文件）
   - `ViewModels/` 文件夹
   - `Views/` 文件夹
5. 确保勾选：
   - ✅ Copy items if needed
   - ✅ Create groups
   - ✅ Uniprep (Target)

### 2. 创建学习计划

**步骤 1：选择考试分类**
- 点击右上角 ➕ 按钮
- 选择考试类型（如"美国本科"）

**步骤 2：选择科目**
- 可多选（如同时备考 SAT 和 AP 物理）
- 查看分数范围

**步骤 3：设置分数**
- 滑动条设定当前分数和目标分数
- 系统自动计算分差

**步骤 4：评估基础**
- 选择：零基础/有基础/冲刺高分
- 影响学习时长计算

**步骤 5：时间规划**
- 设定考试日期
- 选择每日可投入小时数
- 系统生成三阶段计划

### 3. 每日打卡

1. 点击首页"今日打卡"按钮
2. 输入学习时长（快捷按钮或手动输入）
3. 勾选完成的任务
4. 选择今日学习状态（心情）
5. 可选填写学习笔记
6. 点击"完成打卡"

### 4. 查看进度

**主界面展示**:
- 📅 考试倒计时和科目列表
- 📊 三阶段进度时间线
- ✅ 今日任务清单
- 📈 学习统计（完成率、累计时长）
- 📝 最近 5 次打卡记录

## 🔬 核心算法详解

### 每日学习时长计算

```swift
// 1. 标准化分差（转换为百分比）
let normalizedGap = (targetScore - currentScore) / (maxScore - minScore)

// 2. 基础学时需求
let baseHours = normalizedGap * 100 * studyLevel.timeMultiplier

// 3. 考试数量系数
let examMultiplier = 1.0 + (examCount - 1) * 0.3

// 4. 总学时需求
let totalHours = baseHours * examMultiplier

// 5. 每日建议
let dailyHours = min(totalHours / daysRemaining, dailyAvailableHours)
```

### 三阶段划分

```swift
基础扫盲天数 = 总天数 × 40%
专题突破天数 = 总天数 × 35%
模考冲刺天数 = 总天数 × 25%
```

### 完成率计算

```swift
完成率 = 已打卡天数 ÷ 计划总天数 × 100%
阶段进度 = (当前日期 - 阶段开始日期) ÷ 阶段总天数
```

## 🛠️ 开发路线图

### ✅ 已完成
- [x] 详尽的考试数据库（100+ 科目）
- [x] 多步骤智能表单
- [x] 三阶段学习计划生成
- [x] 增强版打卡系统
- [x] 可视化进度追踪
- [x] 本地数据持久化

### 🚧 开发中
- [ ] 支持多个计划并行
- [ ] 学习趋势图表分析
- [ ] 导出 PDF 学习报告

### 📅 未来计划
- [ ] Widget 小组件（Today Extension）
- [ ] 本地推送提醒
- [ ] iCloud 同步
- [ ] iPad 适配
- [ ] 深色模式优化
- [ ] 学习社区（分享进度）

## 🐛 已知问题

- iOS 15 不支持 `Layout` 协议，需要 iOS 16+
- 旧版视图文件（DashboardView、CreatePlanView）保留用于兼容

## 📄 许可证

MIT License

## 👨‍💻 贡献

欢迎提交 Issue 和 Pull Request！

---

**Made with ❤️ by Uniprep Team**
