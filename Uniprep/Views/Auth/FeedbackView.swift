//
//  FeedbackView.swift
//  Uniprep
//
//  反馈与意见
//

import SwiftUI
import UIKit

struct FeedbackView: View {
    @EnvironmentObject var authService: AuthService
    @Environment(\.dismiss) private var dismiss

    @State private var content: String = ""
    @State private var isSubmitting = false
    @State private var showAlert = false
    @State private var alertMessage = ""

    var body: some View {
        Form {
            Section(header: Text("反馈内容")) {
                TextEditor(text: $content)
                    .frame(minHeight: 160)
            }

            Section(footer: Text("提交后将匿名存入后台，仅管理员可见。")) {
                Button(action: submitFeedback) {
                    HStack {
                        Spacer()
                        if isSubmitting {
                            ProgressView()
                        } else {
                            Text("提交反馈")
                                .fontWeight(.semibold)
                        }
                        Spacer()
                    }
                }
                .disabled(content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSubmitting)
            }
        }
        .navigationTitle("反馈与意见")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("关闭") { dismiss() }
            }
        }
        .alert("提示", isPresented: $showAlert) {
            Button("确定", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
    }

    private func submitFeedback() {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        isSubmitting = true
        Task {
            do {
                let deviceInfo = "\(UIDevice.current.model) · iOS \(UIDevice.current.systemVersion)"
                try await SupabaseManager.shared.submitFeedback(
                    content: trimmed,
                    userId: authService.currentUser?.id,
                    deviceInfo: deviceInfo
                )
                content = ""
                alertMessage = "感谢反馈，已成功提交。"
            } catch {
                alertMessage = "提交失败：\(error.localizedDescription)"
            }
            isSubmitting = false
            showAlert = true
        }
    }
}

#Preview {
    NavigationStack {
        FeedbackView()
            .environmentObject(AuthService.shared)
    }
}
