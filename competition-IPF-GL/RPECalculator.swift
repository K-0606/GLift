//
//  RPECalculator.swift
//  competition-IPF-GL
//
//  RPE 力量換算核心：純計算、無狀態。
//  依 RTS RPE 對照表（reps @ RPE → %1RM）推估 1RM 與 back-off 組重量。
//  所有重量參數皆以 kg 計算，顯示/輸入時由呼叫端換算。
//

import Foundation

/// RPE（Rate of Perceived Exertion）力量換算。
enum RPECalculator {
    /// RPE 允許範圍（6.0 ～ 10.0，0.5 一階）。
    static let minRPE = 6.0
    static let maxRPE = 10.0

    /// 對照表支援的 reps 範圍。
    static let minReps = 1
    static let maxReps = 10

    /// 對照表欄位對應的 RPE，順序與 `percentTable` 的每列一致（由高到低）。
    private static let rpeColumns: [Double] = [10, 9.5, 9, 8.5, 8, 7.5, 7, 6.5, 6]

    /// reps(1...10) → 各 RPE 欄位的 %1RM。來源：常見 RTS RPE chart。
    private static let percentTable: [Int: [Double]] = [
        1:  [100.0, 97.8, 95.5, 93.9, 92.2, 90.7, 89.2, 87.8, 86.3],
        2:  [95.5, 93.9, 92.2, 90.7, 89.2, 87.8, 86.3, 85.0, 83.7],
        3:  [92.2, 90.7, 89.2, 87.8, 86.3, 85.0, 83.7, 82.4, 81.1],
        4:  [89.2, 87.8, 86.3, 85.0, 83.7, 82.4, 81.1, 79.9, 78.6],
        5:  [86.3, 85.0, 83.7, 82.4, 81.1, 79.9, 78.6, 77.4, 76.2],
        6:  [83.7, 82.4, 81.1, 79.9, 78.6, 77.4, 76.2, 75.1, 73.9],
        7:  [81.1, 79.9, 78.6, 77.4, 76.2, 75.1, 73.9, 72.3, 70.7],
        8:  [78.6, 77.4, 76.2, 75.1, 73.9, 72.3, 70.7, 69.4, 68.0],
        9:  [76.2, 75.1, 73.9, 72.3, 70.7, 69.4, 68.0, 66.7, 65.3],
        10: [73.9, 72.3, 70.7, 69.4, 68.0, 66.7, 65.3, 64.0, 62.6]
    ]

    /// 查詢某組「reps @ RPE」對應的 %1RM。
    /// reps 須為整數且落在 1...10；RPE 須落在 6...10。RPE 介於 0.5 刻度之間時以線性內插。
    /// 超出表範圍回傳 nil。
    static func percentOf1RM(reps: Int, rpe: Double) -> Double? {
        guard reps >= minReps, reps <= maxReps else { return nil }
        guard rpe >= minRPE, rpe <= maxRPE else { return nil }
        guard let row = percentTable[reps] else { return nil }

        // 將欄位與其 RPE 配對，依 RPE 由小到大排序以利內插。
        let pairs = zip(rpeColumns, row).sorted { $0.0 < $1.0 }

        for i in pairs.indices {
            let current = pairs[i]
            if abs(current.0 - rpe) < 1e-9 { return current.1 }   // 剛好命中欄位
            if current.0 > rpe {
                // rpe 介於 pairs[i-1] 與 pairs[i] 之間（i>0 必成立，因 rpe >= minRPE）。
                let lower = pairs[i - 1]
                let t = (rpe - lower.0) / (current.0 - lower.0)
                return lower.1 + t * (current.1 - lower.1)
            }
        }
        return pairs.last?.1
    }

    /// 以「重量 × reps @ RPE」推估 1RM（e1RM），單位 kg。
    /// e1RM = 重量 ÷ (%1RM / 100)。輸入無效時回傳 nil。
    static func estimatedOneRepMax(weightKg: Double, reps: Int, rpe: Double) -> Double? {
        guard weightKg > 0 else { return nil }
        guard let percent = percentOf1RM(reps: reps, rpe: rpe), percent > 0 else { return nil }
        return weightKg / (percent / 100.0)
    }

    /// 由 e1RM 推估目標「reps @ RPE」的 back-off 組重量，單位 kg。
    /// back-off = e1RM × (%1RM / 100)。輸入無效時回傳 nil。
    static func backoffWeightKg(oneRepMaxKg: Double, reps: Int, rpe: Double) -> Double? {
        guard oneRepMaxKg > 0 else { return nil }
        guard let percent = percentOf1RM(reps: reps, rpe: rpe) else { return nil }
        return oneRepMaxKg * (percent / 100.0)
    }

    /// 四捨五入到最接近的增量（例如 kg 模式 2.5、lb 模式 5）。
    static func rounded(_ value: Double, toNearest increment: Double) -> Double {
        guard increment > 0 else { return value }
        return (value / increment).rounded() * increment
    }
}
