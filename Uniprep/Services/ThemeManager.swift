//
//  ThemeManager.swift
//  Uniprep
//
//  主题管理：预设风格 + 深浅模式
//

import SwiftUI
import Combine

enum ThemeStyle: String, CaseIterable, Codable {
    case forest
    case midnight
    case tech
    case cherry
    case ocean
    case sunset

    var displayName: String {
        switch self {
        case .forest: return "清新森林"
        case .midnight: return "午夜极简"
        case .tech: return "科技之光"
        case .cherry: return "樱花粉梦"
        case .ocean: return "深海蔚蓝"
        case .sunset: return "暖阳晚霞"
        }
    }

    var previewGradient: LinearGradient {
        switch self {
        case .forest:
            return LinearGradient(
                colors: [Color(red: 0.12, green: 0.55, blue: 0.35),
                         Color(red: 0.55, green: 0.85, blue: 0.65)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .midnight:
            return LinearGradient(
                colors: [Color(red: 0.08, green: 0.09, blue: 0.12),
                         Color(red: 0.18, green: 0.12, blue: 0.24)],
                startPoint: .top,
                endPoint: .bottom
            )
        case .tech:
            return LinearGradient(
                colors: [Color(red: 0.00, green: 0.71, blue: 1.00),
                         Color(red: 0.40, green: 0.98, blue: 0.60)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .cherry:
            return LinearGradient(
                colors: [Color(red: 1.00, green: 0.71, blue: 0.76),
                         Color(red: 0.99, green: 0.45, blue: 0.69)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .ocean:
            return LinearGradient(
                colors: [Color(red: 0.06, green: 0.35, blue: 0.55),
                         Color(red: 0.20, green: 0.60, blue: 0.86)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .sunset:
            return LinearGradient(
                colors: [Color(red: 1.00, green: 0.58, blue: 0.29),
                         Color(red: 0.98, green: 0.82, blue: 0.45)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

enum ThemeMode: String, CaseIterable, Codable {
    case system
    case light
    case dark

    var displayName: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色模式"
        case .dark: return "深色模式"
        }
    }

    var preferredColorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

@MainActor
final class ThemeManager: ObservableObject {
    static let shared = ThemeManager()

    @AppStorage("theme_style") private var storedStyle = ThemeStyle.tech.rawValue
    @AppStorage("theme_mode") private var storedMode = ThemeMode.system.rawValue

    var selectedStyle: ThemeStyle {
        get { ThemeStyle(rawValue: storedStyle) ?? .tech }
        set { storedStyle = newValue.rawValue }
    }

    var selectedMode: ThemeMode {
        get { ThemeMode(rawValue: storedMode) ?? .system }
        set { storedMode = newValue.rawValue }
    }

    var preferredColorScheme: ColorScheme? {
        selectedMode.preferredColorScheme
    }
}
