//
//  NotificationSettingsView.swift
//  Uniprep
//

import SwiftUI

/// 通知设置（占位页 + 本地持久化）
struct NotificationSettingsView: View {
    @AppStorage("notifications_enabled") private var notificationsEnabled: Bool = true
    @AppStorage("study_reminder_enabled") private var studyReminderEnabled: Bool = false

    var body: some View {
        Form {
            Section {
                Toggle("启用通知", isOn: $notificationsEnabled)
                Toggle("学习提醒", isOn: $studyReminderEnabled)
                    .disabled(!notificationsEnabled)
            } header: {
                Text("通知")
            } footer: {
                Text("提示：真实推送/本地通知权限申请将在后续版本接入。当前仅做开关持久化。")
            }
        }
        .navigationTitle("通知设置")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationView { NotificationSettingsView() }
}

