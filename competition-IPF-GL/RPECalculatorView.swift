//
//  RPECalculatorView.swift
//  competition-IPF-GL
//
//  RPE 力量換算頁：由「重量 × reps @ RPE」即時推估 1RM，
//  再依目標組數×次數與目標 RPE 推估 back-off 組重量。
//

import SwiftUI

struct RPECalculatorView: View {
    @AppStorage("weightUnit") private var unit: WeightUnit = .kg
    @AppStorage("appTheme") private var appTheme: AppTheme = .system

    // 推估 1RM 輸入
    @State private var liftWeight = ""
    @State private var liftReps = ""
    @State private var liftRPE = 8.0

    // Back-off 輸入
    @State private var backoffSets = ""
    @State private var backoffReps = ""
    @State private var backoffRPE = 8.0

    @FocusState private var focusedField: Field?

    private enum Field { case liftWeight, liftReps, backoffSets, backoffReps }

    // MARK: - 計算

    /// 推估 1RM（kg），無效輸入回傳 nil。
    private var e1RMkg: Double? {
        guard let weight = Double(liftWeight), weight > 0,
              let reps = Int(liftReps) else { return nil }
        return RPECalculator.estimatedOneRepMax(
            weightKg: unit.toKg(weight),
            reps: reps,
            rpe: liftRPE
        )
    }

    /// 推估 1RM 所用的 %1RM。
    private var liftPercent: Double? {
        guard let reps = Int(liftReps) else { return nil }
        return RPECalculator.percentOf1RM(reps: reps, rpe: liftRPE)
    }

    /// Back-off 組重量（kg，未四捨五入）。
    private var backoffWeightKg: Double? {
        guard let e1RM = e1RMkg,
              let reps = Int(backoffReps) else { return nil }
        return RPECalculator.backoffWeightKg(oneRepMaxKg: e1RM, reps: reps, rpe: backoffRPE)
    }

    /// Back-off 所用的 %1RM。
    private var backoffPercent: Double? {
        guard let reps = Int(backoffReps) else { return nil }
        return RPECalculator.percentOf1RM(reps: reps, rpe: backoffRPE)
    }

    /// Back-off 顯示重量：換算為目前單位並四捨五入到合理增量。
    private var backoffDisplayWeight: Double? {
        backoffWeightKg.map {
            RPECalculator.rounded(unit.fromKg($0), toNearest: unit.plateIncrement)
        }
    }

    // MARK: - 提示

    private var liftHint: String? {
        guard !liftReps.isEmpty, let reps = Int(liftReps) else { return nil }
        if reps < RPECalculator.minReps || reps > RPECalculator.maxReps {
            return "次數需介於 \(RPECalculator.minReps)–\(RPECalculator.maxReps)"
        }
        return nil
    }

    private var backoffHint: String? {
        guard !backoffReps.isEmpty, let reps = Int(backoffReps) else { return nil }
        if reps < RPECalculator.minReps || reps > RPECalculator.maxReps {
            return "次數需介於 \(RPECalculator.minReps)–\(RPECalculator.maxReps)"
        }
        return nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("單位", selection: $unit) {
                        ForEach(WeightUnit.allCases) { Text($0.displayName).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }

                // MARK: 推估 1RM
                Section("推估 1RM") {
                    numberField("重量", text: $liftWeight, field: .liftWeight, suffix: unit.displayName)
                    numberField("次數", text: $liftReps, field: .liftReps, suffix: "下", integer: true)
                    rpeStepper("RPE", value: $liftRPE)
                    if let liftHint {
                        Text(liftHint)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }

                Section {
                    resultRow(
                        title: "推估 1RM",
                        value: e1RMkg.map { unit.fromKg($0) },
                        percent: liftPercent,
                        color: .tint,
                        fractionDigits: 1
                    )
                }

                // MARK: Back-off 建議
                Section("Back-off 建議") {
                    numberField("組數", text: $backoffSets, field: .backoffSets, suffix: "組", integer: true)
                    numberField("次數", text: $backoffReps, field: .backoffReps, suffix: "下", integer: true)
                    rpeStepper("目標 RPE", value: $backoffRPE)
                    if let backoffHint {
                        Text(backoffHint)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }

                Section {
                    resultRow(
                        title: "Back-off 重量",
                        value: backoffDisplayWeight,
                        percent: backoffPercent,
                        color: .orange,
                        fractionDigits: 1
                    )
                    if let summary = backoffSummary {
                        HStack {
                            Text("建議組數")
                            Spacer()
                            Text(summary)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .simultaneousGesture(TapGesture().onEnded { focusedField = nil })
            .navigationTitle("RPE 換算")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        ForEach(AppTheme.allCases) { theme in
                            Button { appTheme = theme } label: {
                                Label(theme.displayName, systemImage: theme.icon)
                            }
                        }
                    } label: {
                        Image(systemName: appTheme.icon)
                            .symbolRenderingMode(.hierarchical)
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("完成") { focusedField = nil }
                }
            }
        }
    }

    // MARK: - 子視圖

    /// 當組數與次數皆有效時，顯示「3 × 6 @ RPE 8」摘要。
    private var backoffSummary: String? {
        guard backoffDisplayWeight != nil,
              let sets = Int(backoffSets), sets > 0,
              let reps = Int(backoffReps) else { return nil }
        return "\(sets) × \(reps) @ RPE \(formattedRPE(backoffRPE))"
    }

    private func numberField(_ title: String, text: Binding<String>, field: Field, suffix: String, integer: Bool = false) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0", text: text)
                .keyboardType(integer ? .numberPad : .decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 120)
                .focused($focusedField, equals: field)
            Text(suffix)
                .foregroundStyle(.secondary)
        }
    }

    private func rpeStepper(_ title: String, value: Binding<Double>) -> some View {
        Stepper(
            value: value,
            in: RPECalculator.minRPE...RPECalculator.maxRPE,
            step: 0.5
        ) {
            HStack {
                Text(title)
                Spacer()
                Text(formattedRPE(value.wrappedValue))
                    .font(.headline)
                    .foregroundStyle(.tint)
                    .contentTransition(.numericText())
                    .animation(.default, value: value.wrappedValue)
            }
        }
    }

    private func resultRow(title: String, value: Double?, percent: Double?, color: some ShapeStyle, fractionDigits: Int) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text(title)
                    .font(.title3.bold())
                Spacer()
                Text(value.map { "\($0.formatted(.number.precision(.fractionLength(0...fractionDigits)))) \(unit.displayName)" } ?? "—")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(color)
                    .contentTransition(.numericText())
                    .animation(.default, value: value)
            }

            HStack {
                Text("對應 %1RM")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(percent.map { "\($0.formatted(.number.precision(.fractionLength(1)))) %" } ?? "—")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private func formattedRPE(_ rpe: Double) -> String {
        rpe.formatted(.number.precision(.fractionLength(0...1)))
    }
}

#Preview {
    RPECalculatorView()
}
