//
//  AthleteEditSheet.swift
//  competition-IPF-GL
//
//  新增／編輯選手的表單。所有輸入以顯示單位，儲存時轉回 kg。
//

import SwiftUI
import SwiftData

private func weightString(_ kg: Double, unit: WeightUnit) -> String {
    guard kg > 0 else { return "" }
    return unit.fromKg(kg).formatted(.number.precision(.fractionLength(0...1)))
}

struct AthleteEditSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let athlete: Athlete?
    let unit: WeightUnit

    @State private var name: String
    @State private var sex: Sex
    @State private var bodyweight: String
    @State private var squatBest: String
    @State private var benchBest: String
    @State private var deadliftBest: String
    @State private var squatNext: String
    @State private var benchNext: String
    @State private var deadliftNext: String
    @State private var squatAttemptNo: Int
    @State private var benchAttemptNo: Int
    @State private var deadliftAttemptNo: Int

    private enum EditField: Hashable, CaseIterable {
        case bodyweight
        case squatBest, squatNext
        case benchBest, benchNext
        case deadliftBest, deadliftNext
    }
    @FocusState private var focusedField: EditField?

    private func adjacentField(offset: Int) -> EditField? {
        let all = EditField.allCases
        guard let current = focusedField,
              let idx = all.firstIndex(of: current) else { return nil }
        let next = idx + offset
        guard all.indices.contains(next) else { return nil }
        return all[next]
    }

    init(athlete: Athlete?, unit: WeightUnit) {
        self.athlete = athlete
        self.unit = unit
        _name             = State(initialValue: athlete?.name ?? "")
        _sex              = State(initialValue: athlete?.sex ?? .male)
        _bodyweight       = State(initialValue: weightString(athlete?.bodyweightKg    ?? 0, unit: unit))
        _squatBest        = State(initialValue: weightString(athlete?.squatBestKg     ?? 0, unit: unit))
        _benchBest        = State(initialValue: weightString(athlete?.benchBestKg     ?? 0, unit: unit))
        _deadliftBest     = State(initialValue: weightString(athlete?.deadliftBestKg  ?? 0, unit: unit))
        _squatNext        = State(initialValue: weightString(athlete?.squatNextKg     ?? 0, unit: unit))
        _benchNext        = State(initialValue: weightString(athlete?.benchNextKg     ?? 0, unit: unit))
        _deadliftNext     = State(initialValue: weightString(athlete?.deadliftNextKg  ?? 0, unit: unit))
        _squatAttemptNo   = State(initialValue: athlete?.squatAttemptNo    ?? 1)
        _benchAttemptNo   = State(initialValue: athlete?.benchAttemptNo    ?? 1)
        _deadliftAttemptNo = State(initialValue: athlete?.deadliftAttemptNo ?? 1)
    }

    var body: some View {
        NavigationStack {
            // ScrollViewReader 讓 onChange 可以捲動到聚焦的列，
            // 避免被鍵盤遮住，並使輸入列大致置中於可見區域。
            ScrollViewReader { proxy in
                Form {
                    Section {
                        TextField("選手名稱", text: $name)
                        Picker("性別", selection: $sex) {
                            ForEach(Sex.allCases) { Text($0.displayName).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        numericField("體重", text: $bodyweight, field: .bodyweight)
                    }

                    liftSection("深蹲",
                        best: $squatBest,    bestField: .squatBest,
                        next: $squatNext,    nextField: .squatNext,
                        attemptNo: $squatAttemptNo)
                    liftSection("臥推",
                        best: $benchBest,    bestField: .benchBest,
                        next: $benchNext,    nextField: .benchNext,
                        attemptNo: $benchAttemptNo)
                    liftSection("硬舉",
                        best: $deadliftBest,  bestField: .deadliftBest,
                        next: $deadliftNext,  nextField: .deadliftNext,
                        attemptNo: $deadliftAttemptNo)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: focusedField) { _, newField in
                    guard let field = newField else { return }
                    // 等鍵盤完成彈出動畫後再捲動，確保 visible rect 已更新
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(150))
                        withAnimation(.easeInOut(duration: 0.25)) {
                            proxy.scrollTo(field, anchor: .center)
                        }
                    }
                }
            }
            .navigationTitle(athlete == nil ? "新增選手" : "編輯選手")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") { save() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Button { focusedField = adjacentField(offset: -1) } label: {
                        Image(systemName: "chevron.up")
                    }
                    .disabled(adjacentField(offset: -1) == nil)

                    Button { focusedField = adjacentField(offset: 1) } label: {
                        Image(systemName: "chevron.down")
                    }
                    .disabled(adjacentField(offset: 1) == nil)

                    Spacer()
                    Button("完成") { focusedField = nil }
                }
            }
        }
    }

    // MARK: - 子元件

    @ViewBuilder
    private func liftSection(
        _ title: String,
        best: Binding<String>, bestField: EditField,
        next: Binding<String>, nextField: EditField,
        attemptNo: Binding<Int>
    ) -> some View {
        Section(title) {
            numericField("目前最佳",   text: best, field: bestField)
            numericField("下一把試舉", text: next, field: nextField)
            Stepper(value: attemptNo, in: 1...3) {
                HStack {
                    Text("試舉次數")
                    Spacer()
                    Text("第 \(attemptNo.wrappedValue) 把").foregroundStyle(.secondary)
                }
            }
        }
    }

    /// 點擊整列（含標籤和空白）都能聚焦，並帶 ID 供 ScrollViewReader 定位。
    private func numericField(_ label: String, text: Binding<String>, field: EditField) -> some View {
        HStack {
            Text(label)
            Spacer()
            TextField("0", text: text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 120)
                .focused($focusedField, equals: field)
            Text(unit.displayName).foregroundStyle(.secondary)
        }
        .contentShape(Rectangle())
        .onTapGesture { focusedField = field }
        .id(field)   // ← ScrollViewReader 的捲動錨點
    }

    // MARK: - 儲存

    private func save() {
        let toKg: (String) -> Double = { str in
            guard let v = Double(str), v > 0 else { return 0 }
            return unit.toKg(v)
        }

        if let existing = athlete {
            existing.name              = name
            existing.sex               = sex
            existing.bodyweightKg      = toKg(bodyweight)
            existing.squatBestKg       = toKg(squatBest)
            existing.benchBestKg       = toKg(benchBest)
            existing.deadliftBestKg    = toKg(deadliftBest)
            existing.squatNextKg       = toKg(squatNext)
            existing.benchNextKg       = toKg(benchNext)
            existing.deadliftNextKg    = toKg(deadliftNext)
            existing.squatAttemptNo    = squatAttemptNo
            existing.benchAttemptNo    = benchAttemptNo
            existing.deadliftAttemptNo = deadliftAttemptNo
        } else {
            let a = Athlete(name: name, sex: sex, bodyweightKg: toKg(bodyweight))
            a.squatBestKg       = toKg(squatBest)
            a.benchBestKg       = toKg(benchBest)
            a.deadliftBestKg    = toKg(deadliftBest)
            a.squatNextKg       = toKg(squatNext)
            a.benchNextKg       = toKg(benchNext)
            a.deadliftNextKg    = toKg(deadliftNext)
            a.squatAttemptNo    = squatAttemptNo
            a.benchAttemptNo    = benchAttemptNo
            a.deadliftAttemptNo = deadliftAttemptNo
            modelContext.insert(a)
        }
        dismiss()
    }
}
