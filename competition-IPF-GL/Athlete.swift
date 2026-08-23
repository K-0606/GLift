//
//  Athlete.swift
//  competition-IPF-GL
//
//  SwiftData 選手模型。所有重量內部以 kg 儲存，顯示時依全域單位換算。
//

import Foundation
import SwiftData

@Model
final class Athlete {
    var name: String
    var sex: Sex
    var bodyweightKg: Double

    // 目前各項最佳成功重量（kg）
    var squatBestKg: Double
    var benchBestKg: Double
    var deadliftBestKg: Double

    // 下一把試舉重量（kg）。0 = 未設定，以目前最佳代入預覽
    var squatNextKg: Double
    var benchNextKg: Double
    var deadliftNextKg: Double

    // 當前試舉次數（1-3）。成功或失敗確認後自動 +1。
    var squatAttemptNo: Int
    var benchAttemptNo: Int
    var deadliftAttemptNo: Int

    var addedAt: Date

    init(name: String = "", sex: Sex = .male, bodyweightKg: Double = 0) {
        self.name = name
        self.sex = sex
        self.bodyweightKg = bodyweightKg
        squatBestKg = 0
        benchBestKg = 0
        deadliftBestKg = 0
        squatNextKg = 0
        benchNextKg = 0
        deadliftNextKg = 0
        squatAttemptNo = 1
        benchAttemptNo = 1
        deadliftAttemptNo = 1
        addedAt = Date()
    }

    // MARK: - 計算

    var currentTotalKg: Double { squatBestKg + benchBestKg + deadliftBestKg }

    var currentGL: Double? {
        GLCalculator.points(totalKg: currentTotalKg, bodyweightKg: bodyweightKg, sex: sex)
    }

    /// 預覽總和：有下一把試舉就用，否則沿用目前最佳。
    var previewTotalKg: Double {
        let s = squatNextKg > 0 ? squatNextKg : squatBestKg
        let b = benchNextKg > 0 ? benchNextKg : benchBestKg
        let d = deadliftNextKg > 0 ? deadliftNextKg : deadliftBestKg
        return s + b + d
    }

    /// 所有試舉成功後的 GL 預覽。至少設定一把試舉才顯示，且值需與目前 GL 不同。
    var previewGL: Double? {
        guard squatNextKg > 0 || benchNextKg > 0 || deadliftNextKg > 0 else { return nil }
        let gl = GLCalculator.points(totalKg: previewTotalKg, bodyweightKg: bodyweightKg, sex: sex)
        guard let gl, gl != currentGL else { return nil }
        return gl
    }
}
