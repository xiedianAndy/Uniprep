//
//  UserProfileComponents.swift
//  Uniprep
//
//  Split out subviews to reduce type-check complexity in UserProfileView.swift
//

import SwiftUI
import PhotosUI

struct ProfileHeaderSection: View {
    let user: User
    let isLoading: Bool
    @Binding var selectedPhoto: PhotosPickerItem?

    var body: some View {
        Section {
            HStack(spacing: 16) {
                AvatarPickerView(
                    avatarUrl: user.avatarUrl,
                    displayName: user.displayName,
                    isLoading: isLoading,
                    selectedPhoto: $selectedPhoto
                )

                VStack(alignment: .leading, spacing: 6) {
                    Text(user.displayName)
                        .font(.title2)
                        .fontWeight(.bold)

                    if let email = user.email {
                        Text(email)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    } else if let phone = user.phone {
                        Text(phone)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }

                    if let age = user.age {
                        Text("\(age) 岁")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()
            }
            .padding(.vertical, 8)
        }
        .listRowBackground(Color(.secondarySystemBackground))
    }
}

struct AvatarPickerView: View {
    let avatarUrl: String?
    let displayName: String
    let isLoading: Bool
    @Binding var selectedPhoto: PhotosPickerItem?

    private var url: URL? { avatarUrl.flatMap(URL.init(string:)) }
    private var initial: String { String(displayName.prefix(1)).uppercased() }

    var body: some View {
        PhotosPicker(selection: $selectedPhoto, matching: .images) {
            ZStack {
                avatarImage
                cameraOrSpinnerOverlay
            }
        }
        .disabled(isLoading)
    }

    private var avatarImage: some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image.resizable().aspectRatio(contentMode: .fill)
            default:
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.blue, .purple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        Text(initial)
                            .font(.system(size: 30, weight: .bold))
                            .foregroundColor(.white)
                    )
            }
        }
        .frame(width: 72, height: 72)
        .clipShape(Circle())
    }

    private var cameraOrSpinnerOverlay: some View {
        Group {
            if isLoading {
                Circle()
                    .fill(Color.black.opacity(0.4))
                    .frame(width: 72, height: 72)
                    .overlay(ProgressView().tint(.white))
            } else {
                Circle()
                    .fill(Color.blue.opacity(0.85))
                    .frame(width: 22, height: 22)
                    .overlay(
                        Image(systemName: "camera.fill")
                            .font(.system(size: 11))
                            .foregroundColor(.white)
                    )
                    .offset(x: 24, y: 24)
            }
        }
    }
}

struct AccountSection: View {
    let user: User
    @ObservedObject var profileVM: ProfileViewModel

    var body: some View {
        Section(header: Text("账号设置")) {
            NavigationLink {
                EditProfileView(viewModel: profileVM)
            } label: {
                SettingsRowView(
                    systemImage: "person.circle",
                    title: "编辑资料",
                    value: user.nickname == nil ? "未设置" : "已设置"
                )
            }

            NavigationLink {
                AccountLinkView()
            } label: {
                Label("账号关联", systemImage: "link")
            }
        }
    }
}

struct InfoSection: View {
    let user: User

    var body: some View {
        Section(header: Text("个人信息")) {
            SettingsRowView(systemImage: "person.fill", title: "昵称", value: user.nickname ?? "未设置", showsChevron: false)
            SettingsRowView(systemImage: "calendar", title: "年龄", value: user.ageText, showsChevron: false)
            SettingsRowView(systemImage: "person.2.fill", title: "性别", value: user.gender?.displayName ?? "未设置", showsChevron: false)

            if let email = user.email {
                SettingsRowView(systemImage: "envelope", title: "邮箱", value: email, showsChevron: false)
            }
            if let phone = user.phone {
                SettingsRowView(systemImage: "phone", title: "手机号", value: phone, showsChevron: false)
            }
        }
    }
}

struct AppSection: View {
    var body: some View {
        Section(header: Text("应用设置")) {
            NavigationLink { ThemeCenterView() } label: {
                Label("主题风格", systemImage: "paintpalette")
            }
            NavigationLink { NotificationSettingsView() } label: {
                Label("通知设置", systemImage: "phone.badge.waveform")
            }
            NavigationLink { FeedbackView() } label: {
                Label("反馈与意见", systemImage: "bubble.left.and.bubble.right")
            }
            NavigationLink { AboutView() } label: {
                Label("关于", systemImage: "info.circle")
            }
        }
    }
}

struct LogoutSection: View {
    let isBusy: Bool
    let onLogout: () -> Void

    var body: some View {
        Section {
            Button(role: .destructive, action: onLogout) {
                HStack {
                    Spacer()
                    if isBusy {
                        ProgressView()
                    } else {
                        Text("退出登录")
                    }
                    Spacer()
                }
            }
            .disabled(isBusy)
        }
    }
}

struct SettingsRowView: View {
    let systemImage: String
    let title: String
    let value: String?
    var showsChevron: Bool = true

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .foregroundColor(.primary)
            Text(title)
            Spacer()
            if let value = value {
                Text(value)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}

