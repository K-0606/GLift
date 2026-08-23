//
//  SingleCalculatorView.swift
//  competition-IPF-GL
//
//  單人 IPF GL 計算頁：輸入性別、體重、三項成績，即時換算 GL。
//

import SwiftUI

struct SingleCalculatorView: View {
    @State private var sex: Sex = .male
    @AppStorage("weightUnit") private var unit: WeightUnit = .kg

    @State private var bodyweight = ""
    @State private var squat = ""
    @State private var bench = ""
    @State private var deadlift = ""

    @AppStorage("appTheme") private var appTheme: AppTheme = .system
    @FocusState private var focusedField: Field?

    private enum Field { case bodyweight, squat, bench, deadlift }

    // MARK: - 計算

    private var total: Double {
        [squat, bench, deadlift]
            .compactMap { Double($0) }
            .reduce(0, +)
    }

    private var glPoints: Double? {
        guard let bw = Double(bodyweight), bw > 0, total > 0 else { return nil }
        return GLCalculator.points(
            totalKg: unit.toKg(total),
            bodyweightKg: unit.toKg(bw),
            sex: sex
        )
    }

    private var dotsPoints: Double? {
        guard let bw = Double(bodyweight), bw > 0, total > 0 else { return nil }
        return GLCalculator.dotsPoints(
            totalKg: unit.toKg(total),
            bodyweightKg: unit.toKg(bw),
            sex: sex
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("性別", selection: $sex) {
                        ForEach(Sex.allCases) { Text($0.displayName).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    Picker("單位", selection: $unit) {
                        ForEach(WeightUnit.allCases) { Text($0.displayName).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }

                Section("體重") {
                    numberField("體重", text: $bodyweight, field: .bodyweight)
                }

                Section("三項成績") {
                    numberField("深蹲", text: $squat, field: .squat)
                    numberField("臥推", text: $bench, field: .bench)
                    numberField("硬舉", text: $deadlift, field: .deadlift)
                }

                Section {
                    resultRow
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .simultaneousGesture(TapGesture().onEnded { focusedField = nil })
            .navigationTitle("GL 換算")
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

    private func numberField(_ title: String, text: Binding<String>, field: Field) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0", text: text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 120)
                .focused($focusedField, equals: field)
            Text(unit.displayName)
                .foregroundStyle(.secondary)
        }
    }

    private var resultRow: some View {
        VStack(spacing: 12) {
            HStack {
                Text("總和")
                    .font(.headline)
                Spacer()
                Text(total > 0 ? "\(total.formatted(.number.precision(.fractionLength(0...1)))) \(unit.displayName)" : "—")
                    .font(.headline)
            }

            Divider()

            HStack {
                Text("IPF GL")
                    .font(.title3.bold())
                Spacer()
                Text(glPoints.map { $0.formatted(.number.precision(.fractionLength(2))) } ?? "—")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.tint)
                    .contentTransition(.numericText())
                    .animation(.default, value: glPoints)
            }

            HStack {
                Text("DOTS")
                    .font(.title3.bold())
                Spacer()
                Text(dotsPoints.map { $0.formatted(.number.precision(.fractionLength(2))) } ?? "—")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.orange)
                    .contentTransition(.numericText())
                    .animation(.default, value: dotsPoints)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    SingleCalculatorView()
}
