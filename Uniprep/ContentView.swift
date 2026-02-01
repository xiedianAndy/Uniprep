//
//  ContentView.swift
//  Uniprep
//
//  Created by 谢迪安 on 2026/1/13.
//

import SwiftUI
import Combine

struct ContentView: View {
    @StateObject private var viewModel = ExamPlanViewModel()
    @EnvironmentObject var appStateManager: AppStateManager
    @EnvironmentObject var authService: AuthService
    @State private var showCreatePlan = false
    @State private var showUserProfile = false
    @State private var showPlanManager = false
    
    @ViewBuilder
    private var planToolbarContent: some View {
        Menu {
            Button(action: { showCreatePlan = true }) {
                Label("新建计划", systemImage: "plus")
            }
            Button(action: { showPlanManager = true }) {
                Label("计划管理中心", systemImage: "square.grid.2x2")
            }
        } label: {
            Image(systemName: "ellipsis.circle.fill")
                .font(.title2)
        }
    }
    
    @ViewBuilder
    private var userToolbarContent: some View {
        Button(action: { showUserProfile = true }) {
            AsyncImage(url: authService.currentUser?.avatarUrl.flatMap { URL(string: $0) }) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.blue, .purple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay {
                        Text(authService.currentUser?.displayName.prefix(1).uppercased() ?? "?")
                            .font(.headline)
                            .foregroundColor(.white)
                    }
            }
            .frame(width: 32, height: 32)
            .clipShape(Circle())
        }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                // 主内容 - 使用增强版仪表盘
                EnhancedDashboardView(viewModel: viewModel)
                
                // Toast 提示
                if viewModel.showSuccessToast {
                    VStack {
                        Spacer()
                        ToastView(message: viewModel.toastMessage)
                            .padding(.bottom, 50)
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .animation(.spring(), value: viewModel.showSuccessToast)
                }
            }
            .navigationTitle("Uniprep 备考规划")
#if os(iOS)
            .navigationBarTitleDisplayMode(.large)
#endif
            .toolbar {
#if os(iOS)
                ToolbarItem(placement: .navigationBarLeading) {
                    userToolbarContent
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    planToolbarContent
                }
#else
                ToolbarItem(placement: .primaryAction) {
                    planToolbarContent
                }
#endif
            }
            .sheet(isPresented: $showCreatePlan) {
                MultiStepPlanView(viewModel: viewModel)
            }
            .sheet(isPresented: $showPlanManager) {
                PlanManagementView(viewModel: viewModel)
            }
            .sheet(isPresented: $showUserProfile) {
                NavigationStack {
                    UserProfileView()
                }
                .environmentObject(appStateManager)
                .environmentObject(authService)
            }
            .onReceive(NotificationCenter.default.publisher(for: .showCreatePlan)) { _ in
                showCreatePlan = true
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppStateManager.shared)
        .environmentObject(AuthService.shared)
}
