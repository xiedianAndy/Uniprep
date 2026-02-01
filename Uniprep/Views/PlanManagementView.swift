//
//  PlanManagementView.swift
//  Uniprep
//
//  计划管理中心
//

import SwiftUI

struct PlanManagementView: View {
    @ObservedObject var viewModel: ExamPlanViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var planToDelete: ExamPlan?
    @State private var showDeleteAlert = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if viewModel.plans.isEmpty {
                        EmptyPlansView()
                    } else {
                        ForEach(viewModel.plans) { plan in
                            PlanCard(
                                plan: plan,
                                isSelected: viewModel.currentPlan?.id == plan.id,
                                onSelect: { viewModel.selectPlan(plan.id) },
                                onDelete: {
                                    planToDelete = plan
                                    showDeleteAlert = true
                                }
                            )
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("计划管理中心")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        // 关闭后由上层弹出创建计划
                        dismiss()
                        NotificationCenter.default.post(name: .showCreatePlan, object: nil)
                    } label: {
                        Label("新建计划", systemImage: "plus")
                    }
                }
            }
            .alert("确认删除", isPresented: $showDeleteAlert) {
                Button("取消", role: .cancel) { }
                Button("删除", role: .destructive) {
                    if let plan = planToDelete {
                        viewModel.deletePlan(plan.id)
                    }
                }
            } message: {
                Text("删除后将移除该计划及其学习记录，确定继续吗？")
            }
        }
    }
}

private struct PlanCard: View {
    let plan: ExamPlan
    let isSelected: Bool
    let onSelect: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text(plan.displayName)
                        .font(.headline)
                        .foregroundColor(.primary)

                    Text("考试日期：\(formattedDate(plan.examDate)) · 剩余 \(plan.daysRemaining) 天")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                if isSelected {
                    Text("当前")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.blue)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(8)
                }
            }

            HStack(spacing: 12) {
                Button(action: onSelect) {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                        Text(isSelected ? "已选中" : "设为当前")
                    }
                    .font(.caption)
                    .foregroundColor(.blue)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.blue.opacity(0.12))
                    .cornerRadius(10)
                }

                Spacer()

                Button(action: onDelete) {
                    HStack(spacing: 6) {
                        Image(systemName: "trash")
                        Text("删除")
                    }
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.red.opacity(0.12))
                    .cornerRadius(10)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
    }

    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy年MM月dd日"
        return formatter.string(from: date)
    }
}

private struct EmptyPlansView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray")
                .font(.system(size: 40))
                .foregroundColor(.secondary)
            Text("还没有计划")
                .font(.headline)
            Text("点击右上角新建计划开始你的备考")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}

extension Notification.Name {
    static let showCreatePlan = Notification.Name("showCreatePlan")
}
