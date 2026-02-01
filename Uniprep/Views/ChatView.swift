//
//  ChatView.swift
//  Uniprep
//
//  聊天视图包装（与 AIAssistantView 对齐）
//

import SwiftUI

/// 聊天入口（对外统一命名）
struct ChatView: View {
    @ObservedObject var viewModel: AIViewModel
    
    var body: some View {
        AIAssistantView(viewModel: viewModel)
    }
}

#Preview {
    ChatView(viewModel: AIViewModel())
}
