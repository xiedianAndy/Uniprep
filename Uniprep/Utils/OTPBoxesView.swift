//
//  OTPBoxesView.swift
//  Uniprep
//
//  6 位验证码输入框（可复用）
//

import SwiftUI

/// 6 格验证码输入 UI
struct OTPBoxesView: View {
    @Binding var code: String
    @Binding var isFocused: Bool
    @Binding var showShake: Bool

    private let length = 6
    @FocusState private var internalFocused: Bool

    var body: some View {
        ZStack {
            TextField("", text: Binding(
                get: { code },
                set: { newValue in
                    let filtered = newValue.filter { $0.isNumber }.prefix(length)
                    code = String(filtered)
                }
            ))
            .keyboardType(.numberPad)
            .textContentType(.oneTimeCode)
            .focused($internalFocused)
            .opacity(0.01)
            .frame(height: 1)

            HStack(spacing: 12) {
                ForEach(0..<length, id: \.self) { idx in
                    let char = idx < code.count ? String(code[code.index(code.startIndex, offsetBy: idx)]) : ""
                    let isCurrentInput = isFocused && idx == code.count && code.count < length
                    OTPBoxCell(
                        text: char,
                        isActive: isFocused && idx == min(code.count, length - 1),
                        isCurrentInput: isCurrentInput,
                        showShake: showShake
                    )
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            isFocused = true
            internalFocused = true
        }
        .onAppear {
            internalFocused = isFocused
        }
        .onChange(of: isFocused) { _, newValue in
            if internalFocused != newValue {
                internalFocused = newValue
            }
        }
        .onChange(of: internalFocused) { _, newValue in
            if isFocused != newValue {
                isFocused = newValue
            }
        }
    }
}

private struct OTPBoxCell: View {
    let text: String
    let isActive: Bool
    let isCurrentInput: Bool // 当前输入位置（浅蓝色边框提示）
    let showShake: Bool

    @State private var shakeOffset: CGFloat = 0

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemGray6))
                .frame(width: 48, height: 58)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(borderColor, lineWidth: 2)
                )
                .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)

            Text(text)
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(.primary)
        }
        .offset(x: shakeOffset)
        .onChange(of: showShake) { _, shake in
            guard shake else { return }
            withAnimation(.default.repeatCount(3, autoreverses: true).speed(2)) {
                shakeOffset = -8
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                shakeOffset = 0
            }
        }
    }
    
    /// 边框颜色逻辑：错误 > 已填充激活 > 当前输入 > 透明
    private var borderColor: Color {
        if showShake {
            return Color.red.opacity(0.55)
        } else if isActive {
            return Color.blue
        } else if isCurrentInput {
            return Color.blue.opacity(0.35) // 浅蓝色提示当前输入位置
        } else {
            return Color.clear
        }
    }
}
