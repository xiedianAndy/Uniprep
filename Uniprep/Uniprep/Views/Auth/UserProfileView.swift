//
//  UserProfileView.swift
//  Uniprep
//
//  Simplified personal center with profile editing.
//

import SwiftUI
import PhotosUI

private struct UserProfileListContent: View {
    @ObservedObject var profileVM: ProfileViewModel
    @Binding var selectedPhoto: PhotosPickerItem?
    let onLogout: () -> Void
    let onPhotoPicked: (PhotosPickerItem?) -> Void
    @EnvironmentObject private var themeManager: ThemeManager

    var body: some View {
        List {
            AnyView(
                ProfileHeaderSection(
                    user: profileVM.user,
                    isLoading: profileVM.isLoading,
                    selectedPhoto: $selectedPhoto
                )
            )

            AnyView(AccountSection(user: profileVM.user, profileVM: profileVM))
            AnyView(InfoSection(user: profileVM.user))
            AnyView(AppSection())
            AnyView(LogoutSection(isBusy: profileVM.isLoading, onLogout: onLogout))
        }
        // 避免使用较新的 onChange 重载，降低编译器推断复杂度
        .onChange(of: selectedPhoto) { _, newValue in
            onPhotoPicked(newValue)
        }
        .scrollContentBackground(.hidden)
        .background(themeManager.selectedStyle.previewGradient.opacity(0.06))
    }
}

struct UserProfileView: View {
    @EnvironmentObject var appStateManager: AppStateManager
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.dismiss) private var dismiss
    @StateObject private var profileVM: ProfileViewModel
    @State private var selectedPhoto: PhotosPickerItem?
    
    init() {
        let user = AuthService.shared.currentUser ?? User(
            id: UUID().uuidString,
            email: nil,
            phone: nil,
            nickname: nil,
            avatarUrl: nil,
            emailVerified: false,
            phoneVerified: false,
            birthday: nil,
            gender: nil,
            createdAt: Date(),
            updatedAt: Date()
        )
        _profileVM = StateObject(wrappedValue: ProfileViewModel(user: user))
    }
    
    var body: some View {
        UserProfileListContent(
            profileVM: profileVM,
            selectedPhoto: $selectedPhoto,
            onLogout: performLogout,
            onPhotoPicked: handlePickedPhoto
        )
        .navigationTitle("我的")
        .navigationBarTitleDisplayMode(.inline)
        // 注意：onChange 需要 Equatable。这里监听 currentUser 的 id（String?），避免要求 User: Equatable
        .onChange(of: authService.currentUser?.id) { _, _ in
            if let newUser = authService.currentUser {
                profileVM.user = newUser
            }
        }
        .alert("错误", isPresented: .constant(profileVM.errorMessage != nil)) {
            Button("确定") { profileVM.errorMessage = nil }
        } message: {
            Text(profileVM.errorMessage ?? "")
        }
    }
}

// MARK: - Photo Handling

private extension UserProfileView {
    func performLogout() {
        Task {
            dismiss()
            try? await Task.sleep(nanoseconds: 300_000_000)
            await appStateManager.logout()
        }
    }

    func handlePickedPhoto(_ item: PhotosPickerItem?) {
        Task { await handlePhotoChange(item) }
    }

    func handlePhotoChange(_ item: PhotosPickerItem?) async {
        guard let item = item else { return }
        do {
            if let data = try await item.loadTransferable(type: Data.self) {
                try await profileVM.updateAvatar(data)
            }
        } catch {
            profileVM.errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack {
        UserProfileView()
            .environmentObject(AppStateManager.shared)
            .environmentObject(AuthService.shared)
    }
}

