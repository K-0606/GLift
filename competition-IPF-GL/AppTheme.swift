//
//  AppTheme.swift
//  competition-IPF-GL
//
//  全域主題：透過 @AppStorage 持久化。
//

import SwiftUI

enum AppTheme: String, CaseIterable, Identifiable, Codable {
    case system, light, dark, sport, battle

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system:  return "自動"
        case .light:   return "明亮"
        case .dark:    return "暗色"
        case .sport:   return "競技"
        case .battle:  return "戰鬥"
        }
    }

    var icon: String {
        switch self {
        case .system:  return "circle.lefthalf.filled"
        case .light:   return "sun.max"
        case .dark:    return "moon.fill"
        case .sport:   return "flame.fill"
        case .battle:  return "bolt.fill"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system, .sport:  return nil
        case .light:           return .light
        case .dark, .battle:   return .dark
        }
    }

    /// 覆蓋全局 tint；nil = 沿用系統藍。
    var overrideTint: Color? {
        switch self {
        case .sport:   return Color(red: 0.05, green: 0.28, blue: 0.85)  // 寶藍
        case .battle:  return Color(red: 0.92, green: 0.12, blue: 0.06)  // 競技紅
        default:       return nil
        }
    }

    /// GL 大數字顏色；nil = 沿用 .primary（白/黑）。
    var glNumberColor: Color? {
        switch self {
        case .sport:   return Color(red: 0.95, green: 0.48, blue: 0.0)   // 橘
        case .battle:  return Color(red: 0.92, green: 0.12, blue: 0.06)  // 競技紅
        default:       return nil
        }
    }

    /// 排名 badge 顏色
    func rankColor(for rank: Int) -> Color {
        switch self {
        case .battle:
            switch rank {
            case 1:  return Color(red: 0.92, green: 0.12, blue: 0.06) // 紅
            case 2:  return Color(red: 0.95, green: 0.50, blue: 0.08) // 橙
            case 3:  return Color(red: 0.95, green: 0.78, blue: 0.08) // 金
            default: return .secondary
            }
        case .sport:
            switch rank {
            case 1:  return Color(red: 0.95, green: 0.48, blue: 0.00) // 橘
            case 2:  return Color(red: 0.05, green: 0.28, blue: 0.85) // 寶藍
            case 3:  return Color(red: 0.35, green: 0.55, blue: 0.90) // 淡藍
            default: return .secondary
            }
        default:
            switch rank {
            case 1:  return Color(hue: 0.12, saturation: 0.9, brightness: 0.85)  // 金
            case 2:  return Color(hue: 0.00, saturation: 0.0, brightness: 0.55)  // 銀
            case 3:  return Color(hue: 0.08, saturation: 0.65, brightness: 0.65) // 銅
            default: return .secondary
            }
        }
    }

    /// 戰鬥 / 競技模式字稍大，強調競賽感。
    var glFontSize: CGFloat { (self == .battle || self == .sport) ? 34 : 30 }

    var isBattle: Bool { self == .battle }
}
