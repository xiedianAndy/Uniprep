//
//  EditProfileView.swift
//  Uniprep
//
//  Created by Auto on 2026/1/14.
//

import SwiftUI

/// 编辑用户资料视图
struct EditProfileView: View {
    @ObservedObject var viewModel: ProfileViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var editingField: EditingField?
    
    enum EditingField {
        case nickname
        case birthday
        case gender
    }
    
    var body: some View {
        NavigationView {
            Form {
                // 昵称编辑
                Section {
                    HStack {
                        Label("昵称", systemImage: "person.fill")
                        Spacer()
                        Text(viewModel.user.nickname ?? "未设置")
                            .foregroundColor(.secondary)
                        Image(systemName: "chevron.right")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        editingField = .nickname
                    }
                } header: {
                    Text("基本信息")
                }
                
                // 生日编辑
                Section {
                    HStack {
                        Label("生日", systemImage: "calendar")
                        Spacer()
                        Text(viewModel.user.ageText)
                            .foregroundColor(.secondary)
                        Image(systemName: "chevron.right")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        editingField = .birthday
                    }
                }
                
                // 性别编辑
                Section {
                    HStack {
                        Label("性别", systemImage: "person.2.fill")
                        Spacer()
                        Text(viewModel.user.gender?.displayName ?? "未设置")
                            .foregroundColor(.secondary)
                        Image(systemName: "chevron.right")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        editingField = .gender
                    }
                }
            }
            .navigationTitle("编辑资料")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") {
                        Task {
                            do {
                                print("💾 保存用户资料...")
                                try await viewModel.updateProfile()
                                print("✅ 保存成功，关闭编辑页面")
                                dismiss()
                            } catch {
                                print("❌ 保存失败: \(error.localizedDescription)")
                                // 错误已在 viewModel.errorMessage 中，会通过 alert 显示
                            }
                        }
                    }
                    .disabled(viewModel.isLoading)
                }
            }
            .alert("错误", isPresented: .constant(viewModel.errorMessage != nil)) {
                Button("确定") {
                    viewModel.errorMessage = nil
                }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .sheet(item: $editingField) { field in
                editingSheet(for: field)
            }
        }
    }
    
    @ViewBuilder
    private func editingSheet(for field: EditingField) -> some View {
        switch field {
        case .nickname:
            EditNicknameView(viewModel: viewModel)
        case .birthday:
            EditBirthdayView(viewModel: viewModel)
        case .gender:
            EditGenderView(viewModel: viewModel)
        }
    }
}

extension EditProfileView.EditingField: Identifiable {
    var id: Self { self }
}

// MARK: - 编辑昵称视图

struct EditNicknameView: View {
    @ObservedObject var viewModel: ProfileViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var nickname: String
    
    init(viewModel: ProfileViewModel) {
        self.viewModel = viewModel
        _nickname = State(initialValue: viewModel.user.nickname ?? "")
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("请输入昵称", text: $nickname)
                        .textInputAutocapitalization(.never)
                } header: {
                    Text("昵称")
                } footer: {
                    Text("昵称将显示在您的个人资料中")
                }
            }
            .navigationTitle("编辑昵称")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") {
                        Task {
                            do {
                                try await viewModel.updateNickname(nickname)
                                dismiss()
                            } catch {
                                // 错误已在 viewModel.errorMessage 中
                            }
                        }
                    }
                    .disabled(viewModel.isLoading || nickname.isEmpty)
                }
            }
            .alert("错误", isPresented: .constant(viewModel.errorMessage != nil)) {
                Button("确定") {
                    viewModel.errorMessage = nil
                }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }
}

// MARK: - 编辑生日视图

struct EditBirthdayView: View {
    @ObservedObject var viewModel: ProfileViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var birthday: Date
    
    init(viewModel: ProfileViewModel) {
        self.viewModel = viewModel
        _birthday = State(initialValue: viewModel.user.birthday ?? Date().addingTimeInterval(-18 * 365 * 24 * 60 * 60))
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    DatePicker("生日", selection: $birthday, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                } header: {
                    Text("选择您的生日")
                } footer: {
                    if let age = Calendar.current.dateComponents([.year], from: birthday, to: Date()).year {
                        Text("您今年 \(age) 岁")
                    }
                }
            }
            .navigationTitle("编辑生日")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") {
                        Task {
                            do {
                                try await viewModel.updateBirthday(birthday)
                                dismiss()
                            } catch {
                                // 错误已在 viewModel.errorMessage 中
                            }
                        }
                    }
                    .disabled(viewModel.isLoading)
                }
            }
            .alert("错误", isPresented: .constant(viewModel.errorMessage != nil)) {
                Button("确定") {
                    viewModel.errorMessage = nil
                }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }
}

// MARK: - 编辑性别视图

struct EditGenderView: View {
    @ObservedObject var viewModel: ProfileViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedGender: Gender?
    
    init(viewModel: ProfileViewModel) {
        self.viewModel = viewModel
        _selectedGender = State(initialValue: viewModel.user.gender)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    Picker("性别", selection: $selectedGender) {
                        Text("未设置").tag(nil as Gender?)
                        ForEach(Gender.allCases, id: \.self) { gender in
                            Text(gender.displayName).tag(gender as Gender?)
                        }
                    }
                } header: {
                    Text("选择您的性别")
                }
            }
            .navigationTitle("编辑性别")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") {
                        Task {
                            do {
                                try await viewModel.updateGender(selectedGender)
                                dismiss()
                            } catch {
                                // 错误已在 viewModel.errorMessage 中
                            }
                        }
                    }
                    .disabled(viewModel.isLoading)
                }
            }
            .alert("错误", isPresented: .constant(viewModel.errorMessage != nil)) {
                Button("确定") {
                    viewModel.errorMessage = nil
                }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }
}

#Preview {
    EditProfileView(viewModel: ProfileViewModel(user: User(
        id: "test",
        email: "test@example.com",
        phone: nil,
        nickname: "测试用户",
        avatarUrl: nil,
        emailVerified: true,
        phoneVerified: false,
        birthday: nil,
        gender: nil,
        createdAt: Date(),
        updatedAt: Date()
    )))
}
