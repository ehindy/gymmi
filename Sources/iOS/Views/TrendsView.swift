import SwiftUI

enum ProgressMetricTab: String, CaseIterable, Identifiable {
    case time = "Time"
    case volume = "Volume"
    case sets = "Sets"
    case calories = "Calories"

    var id: String { rawValue }
}

/// Trends tab matching `photo-1.png`, `photo-2.png`, `photo-3.png`:
/// Progress bar chart + Avg line + 4 pill tabs, Exercise Library CTA,
/// Stats 2x2 + Volume Lifted, Muscle Groups Radar chart, and Exercise Stats list.
struct TrendsView: View {
    @EnvironmentObject private var store: WorkoutStore
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var timeframe: StatsTimeframe = .sevenDays
    @State private var progressTab: ProgressMetricTab = .time
    @State private var metricMode: MuscleMetricMode = .reps
    @State private var showExerciseLibrary: Bool = false

    private var filteredWorkouts: [WorkoutSession] {
        guard let cutoff = timeframe.cutoffDate else { return store.workouts }
        return store.workouts.filter { $0.startedAt >= cutoff }
    }

    private var totalDuration: TimeInterval {
        filteredWorkouts.reduce(0) { $0 + $1.duration }
    }

    private var totalCalories: Int {
        Int(filteredWorkouts.reduce(0) { $0 + ($1.activeCalories ?? 0) })
    }

    private var totalReps: Int {
        filteredWorkouts.reduce(0) { $0 + $1.totalReps }
    }

    private var totalSets: Int {
        filteredWorkouts.reduce(0) { $0 + $1.workingSetCount }
    }

    private var totalVolumeKg: Double {
        filteredWorkouts.reduce(0) { $0 + $1.totalVolumeKg }
    }

    private var dateRangeLabel: String {
        let end = Date.now
        let start = timeframe.cutoffDate ?? (store.workouts.last?.startedAt ?? Calendar.current.date(byAdding: .day, value: -6, to: end)!)
        let df = DateFormatter()
        df.dateFormat = "d MMM"
        return "\(df.string(from: start)) - \(df.string(from: end))"
    }

    private var progressBars: [(label: String, value: Double)] {
        let cal = Calendar.current
        let df = DateFormatter()
        df.dateFormat = "EEE"

        return (0..<7).reversed().compactMap { offset in
            guard let day = cal.date(byAdding: .day, value: -offset, to: .now) else { return nil }
            let dayWorkouts = store.workouts(on: day)
            let val: Double
            switch progressTab {
            case .time:
                val = dayWorkouts.reduce(0) { $0 + $1.duration / 60.0 }
            case .volume:
                val = dayWorkouts.reduce(0) { $0 + $1.totalVolumeKg }
            case .sets:
                val = Double(dayWorkouts.reduce(0) { $0 + $1.workingSetCount })
            case .calories:
                val = dayWorkouts.reduce(0) { $0 + ($1.activeCalories ?? 0) }
            }
            return (label: df.string(from: day), value: val)
        }
    }

    private var radarEntries: [(label: String, value: Double)] {
        let focusGroups: [MuscleGroup] = [.back, .shoulders, .core, .chest, .biceps, .quads]
        let map = Dictionary(uniqueKeysWithValues: store.allExercises.map { ($0.id, $0.primaryMuscle) })
        var totals: [MuscleGroup: Double] = [:]

        for workout in filteredWorkouts {
            for set in workout.sets where !set.isWarmup {
                guard let muscle = map[set.exerciseId] else { continue }
                switch metricMode {
                case .reps: totals[muscle, default: 0] += Double(set.reps)
                case .sets: totals[muscle, default: 0] += 1
                case .volume: totals[muscle, default: 0] += set.volumeKg
                }
            }
        }

        return focusGroups.map { group in
            (
                label: store.preferHebrew ? group.hebrewName : group.displayName,
                value: totals[group] ?? 0
            )
        }
    }

    private var practicedExercises: [ExerciseDefinition] {
        let seenIds = Set(store.workouts.flatMap { $0.sets.map(\.exerciseId) })
        let matched = store.allExercises.filter { seenIds.contains($0.id) }
        return matched.isEmpty ? Array(store.allExercises.prefix(8)) : matched
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                GymmiDuoSplit(spacing: 18) {
                    VStack(alignment: .leading, spacing: 20) {
                        progressSection
                        exerciseLibraryButton
                        statsSection
                    }
                } secondary: {
                    VStack(alignment: .leading, spacing: 20) {
                        muscleGroupsSection
                        exerciseStatsSection
                    }
                }
                .padding()
            }
            .background(GymmiTheme.background)
            .navigationTitle(store.preferHebrew ? "טרנדים" : "Trends")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showExerciseLibrary = true
                    } label: {
                        Image(systemName: "magnifyingglass")
                    }
                }
            }
            .sheet(isPresented: $showExerciseLibrary) {
                ExercisePickerView { _ in }
            }
        }
    }

    // MARK: - Progress Card (`photo-1.png`)
    private var progressSection: some View {
        let bars = progressBars
        let maxVal = max(1, bars.map(\.value).max() ?? 1)
        let nonZero = bars.map(\.value).filter { $0 > 0 }
        let avgVal = nonZero.isEmpty ? 0 : nonZero.reduce(0, +) / Double(nonZero.count)

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(store.preferHebrew ? "התקדמות" : "Progress")
                    .font(.title3.bold())
                    .foregroundStyle(GymmiTheme.textPrimary)
                Spacer()
                timeframeMenu
            }

            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(progressHeaderLabel)
                        .font(.caption)
                        .foregroundStyle(GymmiTheme.textSecondary)
                    Text(progressHeadlineValue)
                        .font(.title2.monospacedDigit().bold())
                        .foregroundStyle(GymmiTheme.textPrimary)
                    Text(dateRangeLabel)
                        .font(.caption)
                        .foregroundStyle(GymmiTheme.textSecondary)
                }

                // Vertical Bronze Bar Chart with Avg dashed reference line
                ZStack(alignment: .bottom) {
                    if avgVal > 0 {
                        let ratio = min(1.0, avgVal / maxVal)
                        VStack {
                            Spacer()
                            HStack {
                                Rectangle()
                                    .fill(Color.clear)
                                    .frame(height: 1)
                                    .overlay(
                                        Rectangle()
                                            .stroke(style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                            .foregroundStyle(Color.white.opacity(0.28))
                                    )
                                Text("Avg.")
                                    .font(.caption2.bold())
                                    .foregroundStyle(GymmiTheme.textSecondary)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.white.opacity(0.10))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                            }
                            .padding(.bottom, max(12, 130 * ratio))
                        }
                    }

                    HStack(alignment: .bottom, spacing: 10) {
                        ForEach(Array(bars.enumerated()), id: \.offset) { _, bar in
                            VStack(spacing: 6) {
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .fill(bar.value > 0 ? GymmiTheme.bronze : Color.white.opacity(0.05))
                                    .frame(maxWidth: .infinity)
                                    .frame(height: bar.value > 0 ? max(10, 130 * (bar.value / maxVal)) : 4)
                                Text(bar.label)
                                    .font(.caption2)
                                    .foregroundStyle(GymmiTheme.textSecondary)
                            }
                        }
                    }
                }
                .frame(height: 162)

                // 4 Metric Pill Switcher
                HStack(spacing: 8) {
                    ForEach(ProgressMetricTab.allCases) { tab in
                        let isSelected = progressTab == tab
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                progressTab = tab
                            }
                        } label: {
                            Text(tab.rawValue)
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .background(isSelected ? Color.white : Color.white.opacity(0.08))
                                .foregroundStyle(isSelected ? Color.black : Color.white)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .gymmiCard()
        }
    }

    private var progressHeaderLabel: String {
        switch progressTab {
        case .time: return store.preferHebrew ? "זמן כולל" : "Total Time"
        case .volume: return store.preferHebrew ? "נפח כולל" : "Total Volume"
        case .sets: return store.preferHebrew ? "סה״כ סטים" : "Total Sets"
        case .calories: return store.preferHebrew ? "קלוריות" : "Total Calories"
        }
    }

    private var progressHeadlineValue: String {
        switch progressTab {
        case .time:
            let total = Int(totalDuration)
            let h = total / 3600
            let m = (total % 3600) / 60
            return "\(h) hr \(m) min"
        case .volume:
            return store.weightUnit.format(totalVolumeKg)
        case .sets:
            return "\(totalSets)"
        case .calories:
            return "\(totalCalories.formatted()) kcal"
        }
    }

    private var exerciseLibraryButton: some View {
        Button {
            showExerciseLibrary = true
        } label: {
            Label(store.preferHebrew ? "ספריית תרגילים" : "Exercise Library", systemImage: "magnifyingglass")
                .font(.headline)
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
                .background(GymmiTheme.surface)
                .foregroundStyle(GymmiTheme.textPrimary)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(GymmiTheme.border, lineWidth: 1))
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }

    // MARK: - Stats Section (`photo-2.png`)
    private var statsSection: some View {
        let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(store.preferHebrew ? "סטטיסטיקות" : "Stats")
                    .font(.title3.bold())
                    .foregroundStyle(GymmiTheme.textPrimary)
                Spacer()
                timeframeMenu
            }

            LazyVGrid(columns: columns, spacing: 12) {
                statCard(
                    icon: "dumbbell.fill",
                    label: store.preferHebrew ? "אימונים" : "Workouts",
                    value: "\(filteredWorkouts.count)"
                )
                statCard(
                    icon: "bolt.fill",
                    label: store.preferHebrew ? "זמן כולל" : "Time Logged",
                    value: GymmiTheme.formatCompactDuration(totalDuration)
                )
                statCard(
                    icon: "flame.fill",
                    label: store.preferHebrew ? "קלוריות" : "Calories",
                    value: "\(totalCalories.formatted())"
                )
                statCard(
                    icon: "arrow.left.arrow.right",
                    label: store.preferHebrew ? "חזרות" : "Reps",
                    value: "\(totalReps.formatted())"
                )
            }

            statCard(
                icon: "scalemass.fill",
                label: store.preferHebrew ? "נפח כולל" : "Volume Lifted",
                value: store.weightUnit.format(totalVolumeKg)
            )
        }
    }

    // MARK: - Muscle Groups Radar (`photo-2.png` / `photo-3.png`)
    private var muscleGroupsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(store.preferHebrew ? "קבוצות שרירים" : "Muscle Groups")
                    .font(.title3.bold())
                    .foregroundStyle(GymmiTheme.textPrimary)
                Spacer()
                timeframeMenu
            }

            Picker("", selection: $metricMode) {
                ForEach(MuscleMetricMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            MuscleRadarChart(entries: radarEntries)
                .padding(.top, 6)
        }
        .gymmiCard()
    }

    // MARK: - Exercise Stats List (`photo-3.png`)
    private var exerciseStatsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(store.preferHebrew ? "סטטיסטיקות תרגילים" : "Exercise Stats")
                    .font(.title3.bold())
                    .foregroundStyle(GymmiTheme.textPrimary)
                Spacer()
                Button(store.preferHebrew ? "הכל" : "View All") {
                    showExerciseLibrary = true
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(GymmiTheme.textSecondary)
            }

            VStack(spacing: 0) {
                ForEach(Array(practicedExercises.prefix(8).enumerated()), id: \.element.id) { idx, exercise in
                    HStack {
                        Text(store.exerciseName(exercise))
                            .font(.body.weight(.medium))
                            .foregroundStyle(GymmiTheme.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.bold())
                            .foregroundStyle(GymmiTheme.textTertiary)
                    }
                    .padding(.vertical, 14)

                    if idx < min(practicedExercises.count, 8) - 1 {
                        Divider().overlay(GymmiTheme.border)
                    }
                }
            }
            .padding(.horizontal, 16)
            .background(GymmiTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(GymmiTheme.border, lineWidth: 1))
        }
    }

    private var timeframeMenu: some View {
        Picker("", selection: $timeframe) {
            ForEach(StatsTimeframe.allCases) { tf in
                Text(store.preferHebrew ? tf.hebrewLabel : tf.rawValue).tag(tf)
            }
        }
        .pickerStyle(.menu)
        .tint(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(GymmiTheme.surface)
        .clipShape(Capsule())
    }

    private func statCard(icon: String, label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(label, systemImage: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(GymmiTheme.bronze)
            Text(value)
                .font(.title2.monospacedDigit().bold())
                .foregroundStyle(GymmiTheme.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .gymmiCard()
    }
}
