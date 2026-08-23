//
//  ComparisonView.swift
//  competition-IPF-GL
//

import SwiftUI
import SwiftData

private enum SheetDestination: Identifiable {
    case add
    case edit(Athlete)

    var id: String {
        switch self {
        case .add:        return "add"
        case .edit(let a): return "edit-\(ObjectIdentifier(a).hashValue)"
        }
    }
}

// MARK: - 主頁

struct ComparisonView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Athlete.addedAt) private var athletes: [Athlete]
    @AppStorage("weightUnit") private var unit: WeightUnit = .kg
    @AppStorage("appTheme")   private var appTheme: AppTheme = .system

    @State private var sheetDestination: SheetDestination?
    @State private var showClearAttemptsConfirm = false
    @State private var showClearScoresConfirm   = false
    @State private var showDeleteAllConfirm      = false

    private var rankedAthletes: [Athlete] {
        athletes.sorted { ($0.currentGL ?? -1) > ($1.currentGL ?? -1) }
    }

    private var hasAnyNextAttempt: Bool {
        athletes.contains { $0.squatNextKg > 0 || $0.benchNextKg > 0 || $0.deadliftNextKg > 0 }
    }

    var body: some View {
        NavigationStack {
            Group {
                if athletes.isEmpty { emptyState } else { athleteList }
            }
            .sheet(item: $sheetDestination) { destination in
                switch destination {
                case .add:          AthleteEditSheet(athlete: nil, unit: unit)
                case .edit(let a):  AthleteEditSheet(athlete: a,   unit: unit)
                }
            }
            .navigationTitle("即時榜單")
            .toolbar { toolbarContent }
            .confirmationDialog("清空所有試舉？", isPresented: $showClearAttemptsConfirm, titleVisibility: .visible) {
                Button("清空全部下一把試舉", role: .destructive) {
                    withAnimation { athletes.forEach { $0.squatNextKg = 0; $0.benchNextKg = 0; $0.deadliftNextKg = 0 } }
                }
                Button("取消", role: .cancel) {}
            } message: { Text("每位選手的下一把試舉都會被清除，方便進入下一輪。") }
            .confirmationDialog("清空所有選手成績與體重？", isPresented: $showClearScoresConfirm, titleVisibility: .visible) {
                Button("清空成績與體重", role: .destructive) {
                    withAnimation {
                        athletes.forEach {
                            $0.bodyweightKg = 0
                            $0.squatBestKg = 0;  $0.benchBestKg = 0;  $0.deadliftBestKg = 0
                            $0.squatNextKg = 0;  $0.benchNextKg = 0;  $0.deadliftNextKg = 0
                            $0.squatAttemptNo = 1; $0.benchAttemptNo = 1; $0.deadliftAttemptNo = 1
                        }
                    }
                }
                Button("取消", role: .cancel) {}
            } message: { Text("所有選手的體重與三項成績都會歸零，選手名單仍然保留。") }
            .confirmationDialog("刪除所有選手？", isPresented: $showDeleteAllConfirm, titleVisibility: .visible) {
                Button("刪除全部選手", role: .destructive) {
                    let all = athletes
                    Task { @MainActor in withAnimation { all.forEach { modelContext.delete($0) } } }
                }
                Button("取消", role: .cancel) {}
            } message: { Text("所有選手資料都會被永久刪除，無法復原。") }
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarLeading) {
            Menu {
                ForEach(AppTheme.allCases) { theme in
                    Button { appTheme = theme } label: { Label(theme.displayName, systemImage: theme.icon) }
                }
            } label: {
                Image(systemName: appTheme.icon).symbolRenderingMode(.hierarchical)
            }
            Button { unit = unit == .kg ? .lb : .kg } label: { Text(unit.displayName).bold() }
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
            if !athletes.isEmpty {
                Menu {
                    Section {
                        Button(role: .destructive) { showClearAttemptsConfirm = true } label: {
                            Label("清空所有試舉", systemImage: "arrow.counterclockwise")
                        }
                        .disabled(!hasAnyNextAttempt)
                    }
                    Section {
                        Button(role: .destructive) { showClearScoresConfirm = true } label: {
                            Label("清空所有成績與體重", systemImage: "minus.circle")
                        }
                        Button(role: .destructive) { showDeleteAllConfirm = true } label: {
                            Label("刪除所有選手", systemImage: "trash")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle").tint(.orange)
                }
            }
            Button { sheetDestination = .add } label: { Image(systemName: "person.badge.plus") }
        }
    }

    private var athleteList: some View {
        List {
            ForEach(Array(rankedAthletes.enumerated()), id: \.element.persistentModelID) { idx, athlete in
                Section {
                    Button { sheetDestination = .edit(athlete) } label: {
                        AthleteRowView(rank: idx + 1, athlete: athlete, unit: unit,
                                       glGapAbove: glGapAbove(for: idx))
                    }
                    .buttonStyle(.plain)
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            let toDelete = athlete
                            Task { @MainActor in withAnimation { modelContext.delete(toDelete) } }
                        } label: { Label("刪除", systemImage: "trash") }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("尚無選手", systemImage: "person.3")
        } description: {
            Text("點擊右上角新增選手")
        } actions: {
            Button("新增第一位選手") { sheetDestination = .add }
                .buttonStyle(.borderedProminent)
        }
    }

    private func glGapAbove(for idx: Int) -> Double? {
        guard idx > 0 else { return nil }
        let sorted = rankedAthletes
        guard let above = sorted[idx - 1].currentGL,
              let cur   = sorted[idx].currentGL else { return nil }
        return above - cur
    }
}

// MARK: - 選手卡片

struct AthleteRowView: View {
    let rank: Int
    let athlete: Athlete
    let unit: WeightUnit
    let glGapAbove: Double?

    @AppStorage("appTheme") private var appTheme: AppTheme = .system

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let gap = glGapAbove {
                HStack(spacing: 3) {
                    Image(systemName: "chevron.up").font(.caption2)
                    Text("距上位 \(gap.formatted(.number.precision(.fractionLength(2)))) GL").font(.caption)
                }
                .foregroundStyle(.secondary)
            }

            HStack {
                rankBadge
                Text(athlete.name.isEmpty ? "（未命名）" : athlete.name).font(.headline)
                Text(athlete.sex.displayName).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text("體重 \(unit.fromKg(athlete.bodyweightKg).formatted(.number.precision(.fractionLength(1)))) \(unit.displayName)")
                    .font(.subheadline).foregroundStyle(.secondary)
            }

            liftGrid
            Divider()
            glRow
        }
        .padding(.vertical, 6)
    }

    private var rankBadge: some View {
        Text("#\(rank)")
            .font(.caption.bold())
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(appTheme.rankColor(for: rank).opacity(0.15))
            .foregroundStyle(appTheme.rankColor(for: rank))
            .clipShape(Capsule())
    }

    // 三欄橫向成績 + 總和
    private var liftGrid: some View {
        let anyNext  = athlete.squatNextKg > 0 || athlete.benchNextKg > 0 || athlete.deadliftNextKg > 0
        let curTotal = athlete.currentTotalKg
        let prvTotal = athlete.previewTotalKg

        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 0) {
                liftColumn("深蹲",
                    best: athlete.squatBestKg, next: athlete.squatNextKg, attemptNo: athlete.squatAttemptNo,
                    onSuccess: { athlete.squatBestKg = athlete.squatNextKg; athlete.squatNextKg = 0; athlete.squatAttemptNo = min(athlete.squatAttemptNo + 1, 3) },
                    onClear:   { athlete.squatNextKg = 0; athlete.squatAttemptNo = min(athlete.squatAttemptNo + 1, 3) })

                liftColumn("臥推",
                    best: athlete.benchBestKg, next: athlete.benchNextKg, attemptNo: athlete.benchAttemptNo,
                    onSuccess: { athlete.benchBestKg = athlete.benchNextKg; athlete.benchNextKg = 0; athlete.benchAttemptNo = min(athlete.benchAttemptNo + 1, 3) },
                    onClear:   { athlete.benchNextKg = 0; athlete.benchAttemptNo = min(athlete.benchAttemptNo + 1, 3) })

                liftColumn("硬舉",
                    best: athlete.deadliftBestKg, next: athlete.deadliftNextKg, attemptNo: athlete.deadliftAttemptNo,
                    onSuccess: { athlete.deadliftBestKg = athlete.deadliftNextKg; athlete.deadliftNextKg = 0; athlete.deadliftAttemptNo = min(athlete.deadliftAttemptNo + 1, 3) },
                    onClear:   { athlete.deadliftNextKg = 0; athlete.deadliftAttemptNo = min(athlete.deadliftAttemptNo + 1, 3) })
            }

            if curTotal > 0 {
                Divider().padding(.vertical, 1)
                HStack(spacing: 6) {
                    Text("總和")
                        .font(.caption).foregroundStyle(.secondary)
                        .frame(width: 30, alignment: .leading)
                    Text(unit.fromKg(curTotal).formatted(.number.precision(.fractionLength(0...1))))
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                    if anyNext && prvTotal != curTotal {
                        Image(systemName: "arrow.right").font(.caption2).foregroundStyle(.secondary)
                        Text(unit.fromKg(prvTotal).formatted(.number.precision(.fractionLength(0...1))))
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(.tint)
                    }
                    Text(unit.displayName).font(.caption2).foregroundStyle(.tertiary)
                    Spacer()
                }
            }
        }
    }

    /// 單欄：標籤 → 最佳 → 下把（→ next [#N]）→ 確認按鈕（在各項目下方）
    private func liftColumn(
        _ label: String,
        best: Double, next: Double, attemptNo: Int,
        onSuccess: @escaping () -> Void,
        onClear:   @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.caption).foregroundStyle(.secondary)

            Text(best > 0
                 ? unit.fromKg(best).formatted(.number.precision(.fractionLength(0...1)))
                 : "—")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(best > 0 ? .primary : .tertiary)

            if next > 0 {
                HStack(spacing: 3) {
                    Image(systemName: "arrow.right").font(.caption2).foregroundStyle(.secondary)
                    Text(unit.fromKg(next).formatted(.number.precision(.fractionLength(0...1))))
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(.tint)
                    Text("#\(attemptNo)")
                        .font(.caption2.bold())
                        .padding(.horizontal, 4).padding(.vertical, 1)
                        .background(.secondary.opacity(0.15))
                        .foregroundStyle(.secondary)
                        .clipShape(Capsule())
                }

                // 試舉確認按鈕：直接在該項目數字下方
                Menu {
                    Button { onSuccess() } label: { Label("確認成功", systemImage: "checkmark.circle.fill") }
                    Button(role: .destructive) { onClear() } label: { Label("失敗，進入下一把", systemImage: "xmark.circle") }
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "ellipsis.circle.fill")
                        Text("第\(attemptNo)把")
                    }
                    .font(.caption2.bold())
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Color.accentColor.opacity(0.12))
                    .foregroundStyle(.tint)
                    .clipShape(Capsule())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var glRow: some View {
        HStack(alignment: .center, spacing: 8) {
            Group {
                if let gl = athlete.currentGL {
                    Text(gl.formatted(.number.precision(.fractionLength(2))))
                        .foregroundStyle(appTheme.glNumberColor ?? .primary)
                } else {
                    Text("—").foregroundStyle(.secondary)
                }
            }
            .font(.system(size: appTheme.glFontSize, weight: .bold, design: .rounded))

            if let preview = athlete.previewGL {
                let diff = preview - (athlete.currentGL ?? 0)
                VStack(spacing: 1) {
                    Text(diff >= 0
                         ? "+\(diff.formatted(.number.precision(.fractionLength(2))))"
                         : diff.formatted(.number.precision(.fractionLength(2))))
                        .font(.caption.bold())
                        .foregroundStyle(diff > 0 ? .green : .orange)
                    Image(systemName: "arrow.right").font(.caption).foregroundStyle(.secondary)
                }
                Text(preview.formatted(.number.precision(.fractionLength(2))))
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .foregroundStyle(diff > 0 ? .green : .primary)
            }
        }
    }
}
