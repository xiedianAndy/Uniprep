//
//  ToastView.swift
//  Uniprep
//
//  Created by Auto on 2026/1/14.
//

import SwiftUI

/// Toast 提示视图
struct ToastView: View {
    let message: String
    @EnvironmentObject private var themeManager: ThemeManager
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.white)
            
            Text(message)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.white)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(
            Capsule()
                .fill(themeManager.selectedStyle.previewGradient.opacity(0.85))
                .shadow(color: .black.opacity(0.3), radius: 10, y: 5)
        )
    }
}

#Preview {
    VStack {
        Spacer()
        ToastView(message: "资料已保存")
            .padding()
    }
    .background(Color.gray.opacity(0.2))
}
