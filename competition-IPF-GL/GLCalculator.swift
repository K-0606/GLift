//
//  GLCalculator.swift
//  competition-IPF-GL
//
//  IPF GL (Goodlift) points calculation core.
//  目前僅支援 Classic（無裝備）三項全能，之後可擴充 Equipped 與臥推單項。
//

import Foundation

/// 選手性別。GL 係數依性別不同。
enum Sex: String, CaseIterable, Identifiable, Codable {
    case male
    case female

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .male: return "男"
        case .female: return "女"
        }
    }
}

/// 重量顯示單位。內部一律以 kg 計算 GL，僅在顯示/輸入時換算。
enum WeightUnit: String, CaseIterable, Identifiable, Codable {
    case kg
    case lb

    var id: String { rawValue }

    var displayName: String { rawValue.uppercased() }

    /// 1 kg = 2.2046226218 lb
    static let lbPerKg = 2.2046226218

    /// 將此單位的數值轉為 kg。
    func toKg(_ value: Double) -> Double {
        switch self {
        case .kg: return value
        case .lb: return value / Self.lbPerKg
        }
    }

    /// 將 kg 數值轉為此單位。
    func fromKg(_ kg: Double) -> Double {
        switch self {
        case .kg: return kg
        case .lb: return kg * Self.lbPerKg
        }
    }

    /// 槓鈴配重的合理增量：kg 以 2.5 為一階，lb 以 5 為一階。
    var plateIncrement: Double {
        switch self {
        case .kg: return 2.5
        case .lb: return 5
        }
    }
}

/// IPF GL 分數計算。
enum GLCalculator {
    /// 指數模型係數：GL = 總和 × 100 / (A − B·e^(−C·體重))
    struct Coefficients {
        let a: Double
        let b: Double
        let c: Double
    }

    /// 取得 Classic（無裝備）三項全能的係數（2020 官方值）。
    static func coefficients(for sex: Sex) -> Coefficients {
        switch sex {
        case .male:
            return Coefficients(a: 1199.72839, b: 1025.18162, c: 0.00921)
        case .female:
            return Coefficients(a: 610.32796, b: 1045.59282, c: 0.03048)
        }
    }

    /// 計算 GL 分數。所有重量參數皆為 kg。輸入無效（≤0）時回傳 nil。
    static func points(totalKg: Double, bodyweightKg: Double, sex: Sex) -> Double? {
        guard totalKg > 0, bodyweightKg > 0 else { return nil }
        let coeff = coefficients(for: sex)
        let denominator = coeff.a - coeff.b * exp(-coeff.c * bodyweightKg)
        guard denominator > 0 else { return nil }
        return totalKg * 100.0 / denominator
    }

    // MARK: - DOTS

    /// 四次多項式係數：DOTS = 總和 × 500 / (a·BW⁴ + b·BW³ + c·BW² + d·BW + e)
    struct DOTSCoefficients {
        let a, b, c, d, e: Double
    }

    static func dotsCoefficients(for sex: Sex) -> DOTSCoefficients {
        switch sex {
        case .male:
            return DOTSCoefficients(a: -0.0000010930, b: 0.0007391293, c: -0.1918759221, d: 24.0900756, e: -307.75076)
        case .female:
            return DOTSCoefficients(a: -0.0000010706, b: 0.0005158568, c: -0.1126655495, d: 13.6175032, e: -57.96288)
        }
    }

    /// 計算 DOTS 分數。所有重量參數皆為 kg。輸入無效（≤0）時回傳 nil。
    static func dotsPoints(totalKg: Double, bodyweightKg: Double, sex: Sex) -> Double? {
        guard totalKg > 0, bodyweightKg > 0 else { return nil }
        let c = dotsCoefficients(for: sex)
        let bw = bodyweightKg
        let denominator = c.a * pow(bw, 4) + c.b * pow(bw, 3) + c.c * pow(bw, 2) + c.d * bw + c.e
        guard denominator > 0 else { return nil }
        return totalKg * 500.0 / denominator
    }
}
