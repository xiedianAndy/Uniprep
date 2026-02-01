//
//  ThemeCenterView.swift
//  Uniprep
//
//  主题中心
//

import SwiftUI

struct ThemeCenterView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // 深浅模式
                VStack(alignment: .leading, spacing: 8) {
                    Text("显示模式")
                        .font(.headline)
                    Picker("显示模式", selection: Binding(
                        get: { themeManager.selectedMode },
                        set: { themeManager.selectedMode = $0 }
                    )) {
                        ForEach(ThemeMode.allCases, id: \.self) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .padding()
                .background(Color(.systemBackground))
                .cornerRadius(16)
                .shadow(color: .black.opacity(0.05), radius: 8, y: 4)

                // 主题风格
                VStack(alignment: .leading, spacing: 12) {
                    Text("主题风格")
                        .font(.headline)
                    ForEach(ThemeStyle.allCases, id: \.self) { style in
                        ThemeCard(
                            style: style,
                            isSelected: themeManager.selectedStyle == style,
                            onSelect: { themeManager.selectedStyle = style }
                        )
                    }
                }
                .padding()
                .background(Color(.systemBackground))
                .cornerRadius(16)
                .shadow(color: .black.opacity(0.05), radius: 8, y: 4)
            }
            .padding()
        }
        .navigationTitle("主题中心")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("关闭") { dismiss() }
            }
        }
    }
}

private struct ThemeCard: View {
    let style: ThemeStyle
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(style.previewGradient)
                    .frame(width: 54, height: 36)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.5), lineWidth: 1)
                    )

                Text(style.displayName)
                    .font(.subheadline)
                    .foregroundColor(.primary)

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .blue : .secondary)
            }
            .padding()
            .background(Color(.secondarySystemBackground))
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack {
        ThemeCenterView()
            .environmentObject(ThemeManager.shared)
    }
}
