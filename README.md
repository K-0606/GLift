# GLift

台灣健力競賽用的 IPF GL（Goodlift）積分計算與即時榜單 App，以 SwiftUI + SwiftData 開發，支援 iPhone。

---

## 背景與用途

台灣健力比賽常採用合併量級制（如 59+66 kg、74+83 kg 混排），選手最終依 **GL 積分**排名而非體重量級。GLift 提供兩個核心功能：

1. **GL 換算**：單人輸入體重與三項成績，即時換算 IPF GL 分數與 DOTS 分數。
2. **即時榜單**：現場多選手同時比較，依 GL 即時排名，並可輸入下一把試舉做預覽。

---

## 功能總覽

### GL 換算頁（SingleCalculatorView）
- 輸入性別、體重、深蹲 / 臥推 / 硬舉成績
- 即時顯示總和、IPF GL 積分、DOTS 積分
- 所有數字支援 kg / lb 切換

### 即時榜單頁（ComparisonView）
- 新增多名選手，依目前 GL 積分降序排列
- 每張選手卡片顯示：
  - 排名 badge（金/銀/銅，戰鬥/競技模式有獨特配色）
  - 目前最佳深蹲 / 臥推 / 硬舉（三欄橫排）
  - 下一把試舉重量 + 試舉次數（#1/#2/#3）
  - 試舉確認按鈕（各項目下方：確認成功 / 失敗進入下一把）
  - 目前總和 → 預覽總和
  - GL 積分 → 預覽 GL（含分差）
  - 距上位 GL 差距
- 滑動左刪除單一選手
- 點擊整張卡片進入編輯

### 編輯選手（AthleteEditSheet）
- 輸入姓名、性別、體重
- 每個項目可設定：目前最佳、下一把試舉、試舉次數（Stepper）
- 點擊列標籤即可聚焦對應輸入框
- 鍵盤工具列：↑↓ 欄位切換 + 完成
- 輸入時自動捲動到中間，不被鍵盤遮住

### 主題系統
| 主題 | 色調 | 深/淺色 |
|------|------|---------|
| 自動 | 系統預設藍 | 跟隨系統 |
| 明亮 | 系統預設藍 | 強制淺色 |
| 暗色 | 系統預設藍 | 強制深色 |
| 競技 | tint 寶藍 + GL 橘色 | 跟隨系統 |
| 戰鬥 | tint 競技紅 + GL 紅色 | 強制深色 |

### 清除功能（右上角 ⋯ 選單）
- 清空所有試舉（輪次之間快速重置）
- 清空所有成績與體重（保留選手名單）
- 刪除所有選手

---

## 技術架構

| 層面 | 技術 |
|------|------|
| UI 框架 | SwiftUI |
| 資料持久化 | SwiftData（`@Model`、`@Query`、`modelContainer`） |
| 狀態管理 | `@State`、`@AppStorage`、`@FocusState`、`@Environment` |
| 導覽 | `TabView` + `NavigationStack` + `sheet(item:)` |
| 主題 | `@AppStorage("appTheme")` + `.preferredColorScheme()` + `.tint()` |
| 捲動 | `ScrollViewReader` + `proxy.scrollTo(_:anchor:)` |
| 最低支援版本 | iOS 17 |
| 語言 | Swift 5.10 |

---

## 計分公式

### IPF GL（Goodlift）2020
```
GL = Total × 100 / (A − B × e^(−C × BW))
```

| 性別 | A | B | C |
|------|---|---|---|
| 男 | 1199.72839 | 1025.18162 | 0.00921 |
| 女 | 610.32796 | 1045.59282 | 0.03048 |

> 來源：IPF Technical Rules 2020

### DOTS 2019
```
DOTS = Total × 500 / (a·BW⁴ + b·BW³ + c·BW² + d·BW + e)
```

| 性別 | a | b | c | d | e |
|------|---|---|---|---|---|
| 男 | −0.0000010930 | 0.0007391293 | −0.1918759221 | 24.0900756 | −307.75076 |
| 女 | −0.0000010706 | 0.0005158568 | −0.1126655495 | 13.6175032 | −57.96288 |

> 來源：Konertz 2019

---

## 檔案結構

```
competition-IPF-GL/
├── GLCalculator.swift        # 計算核心：GL / DOTS 公式、Sex / WeightUnit enum
├── Athlete.swift             # SwiftData @Model：選手資料模型（體重、三項成績、試舉次數）
├── AppTheme.swift            # 主題 enum：5 種配色、colorScheme、tintColor、rankColor
├── ContentView.swift         # 根視圖：TabView + 套用主題（preferredColorScheme / tint）
├── SingleCalculatorView.swift # 「換算」頁：單人 GL + DOTS 即時計算
├── ComparisonView.swift      # 「榜單」頁：多人即時比較 + AthleteRowView 選手卡片
├── AthleteEditSheet.swift    # 新增 / 編輯選手 Sheet：輸入表單 + ScrollViewReader
├── Assets.xcassets/
│   ├── AppIcon.appiconset/   # GLift App Icon（1024×1024）
│   └── AccentColor.colorset/
└── GLift_icon/               # 原始圖示素材（svg / 120 / 180 / 512 / 1024 png）
```

---

## 資料模型（Athlete）

```swift
@Model class Athlete {
    var name: String
    var sex: Sex                    // .male / .female
    var bodyweightKg: Double

    // 目前各項最佳（kg）
    var squatBestKg, benchBestKg, deadliftBestKg: Double

    // 下一把試舉（kg）；0 = 未設定
    var squatNextKg, benchNextKg, deadliftNextKg: Double

    // 試舉次數（1–3），確認成功或失敗後自動 +1
    var squatAttemptNo, benchAttemptNo, deadliftAttemptNo: Int

    var addedAt: Date

    // 計算屬性
    var currentTotalKg: Double      // 目前三項總和
    var previewTotalKg: Double      // 有試舉時的預覽總和
    var currentGL: Double?          // 目前 GL 積分
    var previewGL: Double?          // 試舉成功後的預覽 GL（與 currentGL 不同時才回傳）
}
```

---

## 版本紀錄

### v1.0（2026-08-23）
首個完整功能版本。

**新增功能**
- GL + DOTS 即時換算（單人）
- 多人即時榜單（SwiftData 持久化）
- 試舉系統：目前最佳 + 下一把試舉 + 試舉次數（#1–3）
- 試舉確認按鈕整合進各項目欄位下方
- 5 種主題：自動 / 明亮 / 暗色 / 競技 / 戰鬥
- kg / lb 單位切換（全域同步）
- 三欄橫排成績顯示（標籤在上、數字在下）
- 輸入時自動捲動聚焦欄位到畫面中間
- 鍵盤工具列 ↑↓ 欄位快速切換
- 點擊列標籤直接聚焦輸入框
- 選手卡片獨立分開（Section per athlete）
- 清除選單：清空試舉 / 清空成績 / 刪除全部選手
- GLift App Icon
