//
//  FocusReportView.swift
//  Uniprep
//
//  专注统计报告（按任务分类汇总）
//

import SwiftUI

struct FocusReportView: View {
    @ObservedObject var viewModel: FocusSessionViewModel
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var themeManager: ThemeManager
    @State private var trendRange: TrendRange = .week
    @State private var selectedDay: HeatmapDay?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                summaryHeader
                trendSection
                heatmapSection
                if summaries.isEmpty {
                    emptyState
                } else {
                    ForEach(summaries, id: \.title) { item in
                        summaryCard(item)
                    }
                }
            }
            .padding()
        }
        .navigationTitle("专注报告")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("关闭") { dismiss() }
            }
        }
        .sheet(item: $selectedDay) { day in
            FocusDayDetailView(day: day, sessions: sessions(for: day.date))
        }
    }

    private var totalMinutes: Int {
        viewModel.sessions.reduce(0) { $0 + $1.durationMinutes }
    }

    private var totalSessions: Int {
        viewModel.sessions.count
    }

    private var summaries: [FocusSummaryItem] {
        let grouped = Dictionary(grouping: viewModel.sessions, by: { $0.focusItem })
        return grouped.map { key, value in
            let minutes = value.reduce(0) { $0 + $1.durationMinutes }
            return FocusSummaryItem(title: key, totalMinutes: minutes, sessions: value.count)
        }
        .sorted { $0.totalMinutes > $1.totalMinutes }
    }

    private var summaryHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("总计")
                .font(.headline)
            HStack {
                Text("专注次数 \(totalSessions)")
                Spacer()
                Text("专注时长 \(totalMinutes) 分钟")
            }
            .font(.subheadline)
            .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemBackground))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(themeManager.selectedStyle.previewGradient.opacity(0.25), lineWidth: 1)
        )
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
    }

    private var trendSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("趋势")
                    .font(.headline)
                Spacer()
                Picker("趋势", selection: $trendRange) {
                    Text("周").tag(TrendRange.week)
                    Text("月").tag(TrendRange.month)
                }
                .pickerStyle(.segmented)
                .frame(width: 120)
            }
            LineChartView(
                data: trendData,
                maxValue: trendMaxValue,
                averageValue: trendAverageValue,
                maxIndex: trendMaxIndex,
                gradient: themeManager.selectedStyle.previewGradient
            )
                .frame(height: 160)
        }
        .padding()
        .background(Color(.systemBackground))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(themeManager.selectedStyle.previewGradient.opacity(0.25), lineWidth: 1)
        )
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
    }

    private var heatmapSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("近四周热力图")
                .font(.headline)
            HeatmapView(
                days: heatmapDays,
                maxValue: heatmapMaxValue,
                gradient: themeManager.selectedStyle.previewGradient,
                onSelect: { day in
                    selectedDay = day
                }
            )
                .frame(height: 120)
        }
        .padding()
        .background(Color(.systemBackground))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(themeManager.selectedStyle.previewGradient.opacity(0.25), lineWidth: 1)
        )
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
    }

    private var trendData: [ChartPoint] {
        switch trendRange {
        case .week:
            return buildWeekData()
        case .month:
            return buildMonthData()
        }
    }

    private var trendMaxValue: Int {
        max(trendData.map { $0.value }.max() ?? 1, 1)
    }

    private var trendAverageValue: Int {
        guard !trendData.isEmpty else { return 0 }
        let sum = trendData.reduce(0) { $0 + $1.value }
        return Int(Double(sum) / Double(trendData.count))
    }

    private var trendMaxIndex: Int? {
        guard let max = trendData.map(\.value).max() else { return nil }
        return trendData.firstIndex { $0.value == max }
    }

    private func buildWeekData() -> [ChartPoint] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var points: [ChartPoint] = []
        for i in (0..<7).reversed() {
            let day = calendar.date(byAdding: .day, value: -i, to: today) ?? today
            let label = dayLabel(day)
            let minutes = viewModel.sessions
                .filter { calendar.isDate($0.date, inSameDayAs: day) }
                .reduce(0) { $0 + $1.durationMinutes }
            points.append(.init(label: label, value: minutes))
        }
        return points
    }

    private func buildMonthData() -> [ChartPoint] {
        let calendar = Calendar.current
        let today = Date()
        var points: [ChartPoint] = []
        for i in (0..<6).reversed() {
            let monthDate = calendar.date(byAdding: .month, value: -i, to: today) ?? today
            let comps = calendar.dateComponents([.year, .month], from: monthDate)
            let label = "\(comps.month ?? 1)月"
            let minutes = viewModel.sessions
                .filter {
                    let c = calendar.dateComponents([.year, .month], from: $0.date)
                    return c.year == comps.year && c.month == comps.month
                }
                .reduce(0) { $0 + $1.durationMinutes }
            points.append(.init(label: label, value: minutes))
        }
        return points
    }

    private func dayLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "E"
        return formatter.string(from: date)
    }

    private var heatmapDays: [HeatmapDay] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var result: [HeatmapDay] = []
        for i in (0..<28).reversed() {
            let day = calendar.date(byAdding: .day, value: -i, to: today) ?? today
            let minutes = viewModel.sessions
                .filter { calendar.isDate($0.date, inSameDayAs: day) }
                .reduce(0) { $0 + $1.durationMinutes }
            result.append(HeatmapDay(date: day, minutes: minutes))
        }
        return result
    }

    private var heatmapMaxValue: Int {
        max(heatmapDays.map { $0.minutes }.max() ?? 1, 1)
    }

    private func sessions(for date: Date) -> [FocusSession] {
        let calendar = Calendar.current
        return viewModel.sessions.filter { calendar.isDate($0.date, inSameDayAs: date) }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "timer")
                .font(.system(size: 32))
                .foregroundColor(.secondary)
            Text("还没有专注记录")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    private func summaryCard(_ item: FocusSummaryItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(item.title)
                .font(.headline)
            HStack {
                Text("次数 \(item.sessions)")
                Spacer()
                Text("时长 \(item.totalMinutes) 分钟")
            }
            .font(.subheadline)
            .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemBackground))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(themeManager.selectedStyle.previewGradient.opacity(0.2), lineWidth: 1)
        )
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
    }
}

private struct FocusSummaryItem {
    let title: String
    let totalMinutes: Int
    let sessions: Int
}

private enum TrendRange: String {
    case week
    case month
}

private struct ChartPoint {
    let label: String
    let value: Int
}

private struct LineChartView: View {
    let data: [ChartPoint]
    let maxValue: Int
    let averageValue: Int
    let maxIndex: Int?
    let gradient: LinearGradient

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let points = normalizedPoints(width: width, height: height)
            let avgY = averageLineY(height: height)

            ZStack {
                // 平均值标线
                Path { path in
                    path.move(to: CGPoint(x: 0, y: avgY))
                    path.addLine(to: CGPoint(x: width, y: avgY))
                }
                .stroke(Color.secondary.opacity(0.4), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                
                Text("均值 \(averageValue)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .position(x: width - 28, y: max(8, avgY - 10))

                Path { path in
                    for (idx, point) in points.enumerated() {
                        if idx == 0 {
                            path.move(to: point)
                        } else {
                            path.addLine(to: point)
                        }
                    }
                }
                .stroke(gradient, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))

                ForEach(Array(points.enumerated()), id: \.offset) { index, point in
                    Circle()
                        .fill(gradient)
                        .frame(width: 6, height: 6)
                        .position(point)
                    Text(data[index].label)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .position(x: point.x, y: height + 8)
                }

                // 最大值标记
                if let maxIndex, maxIndex < points.count {
                    let maxPoint = points[maxIndex]
                    Circle()
                        .stroke(Color.white, lineWidth: 2)
                        .background(Circle().fill(gradient))
                        .frame(width: 10, height: 10)
                        .position(maxPoint)
                    Text("峰值 \(data[maxIndex].value)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .position(x: maxPoint.x, y: maxPoint.y - 14)
                }
            }
        }
    }

    private func normalizedPoints(width: CGFloat, height: CGFloat) -> [CGPoint] {
        guard data.count > 1 else { return [] }
        let stepX = width / CGFloat(max(data.count - 1, 1))
        return data.enumerated().map { idx, item in
            let ratio = maxValue > 0 ? CGFloat(item.value) / CGFloat(maxValue) : 0
            let x = CGFloat(idx) * stepX
            let y = height - max(6, height * ratio)
            return CGPoint(x: x, y: y)
        }
    }

    private func averageLineY(height: CGFloat) -> CGFloat {
        let ratio = maxValue > 0 ? CGFloat(averageValue) / CGFloat(maxValue) : 0
        return height - max(6, height * ratio)
    }
}

private struct HeatmapDay: Identifiable {
    let id = UUID()
    let date: Date
    let minutes: Int
}

private struct HeatmapView: View {
    let days: [HeatmapDay]
    let maxValue: Int
    let gradient: LinearGradient
    let onSelect: (HeatmapDay) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 6) {
            ForEach(days) { day in
                RoundedRectangle(cornerRadius: 6)
                    .fill(gradient.opacity(intensity(for: day.minutes)))
                    .frame(height: 16)
                    .onTapGesture {
                        onSelect(day)
                    }
            }
        }
    }

    private func intensity(for minutes: Int) -> Double {
        guard maxValue > 0 else { return 0.12 }
        let ratio = Double(minutes) / Double(maxValue)
        return max(0.12, min(1.0, ratio))
    }
}

private struct FocusDayDetailView: View {
    let day: HeatmapDay
    let sessions: [FocusSession]
    @Environment(\.dismiss) private var dismiss
    
    private var totalMinutes: Int {
        sessions.reduce(0) { $0 + $1.durationMinutes }
    }
    
    private var groupedStats: [(String, Int)] {
        let grouped = Dictionary(grouping: sessions, by: { $0.focusItem })
        return grouped.map { key, value in
            (key, value.reduce(0) { $0 + $1.durationMinutes })
        }
        .sorted { $0.1 > $1.1 }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("当天总览") {
                    HStack {
                        Text("总分钟")
                        Spacer()
                        Text("\(totalMinutes) 分钟")
                            .foregroundColor(.secondary)
                    }
                }
                
                Section("分项统计") {
                    if groupedStats.isEmpty {
                        Text("暂无分项记录")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(groupedStats, id: \.0) { item, minutes in
                            HStack {
                                Text(item)
                                Spacer()
                                Text("\(minutes) 分钟")
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                
                Section("明细记录") {
                if sessions.isEmpty {
                    Text("当天没有专注记录")
                        .foregroundColor(.secondary)
                } else {
                    ForEach(sessions) { session in
                        HStack {
                            Text(session.focusItem)
                            Spacer()
                            Text("\(session.durationMinutes) 分钟")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                }
            }
            .navigationTitle(dayTitle(day.date))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }

    private func dayTitle(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy年MM月dd日"
        return formatter.string(from: date)
    }
}

#Preview {
    NavigationStack {
        FocusReportView(viewModel: FocusSessionViewModel())
    }
}
