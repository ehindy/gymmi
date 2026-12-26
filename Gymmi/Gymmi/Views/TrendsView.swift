import SwiftUI

enum GymmiStatsTimeframe: String, CaseIterable, Identifiable {
    case sevenDays = "Last 7 Days"
    case thirtyDays = "Last 30 Days"
    case allTime = "All Time"

    var id: String { rawValue }
    var hebrewLabel: String {
        switch self {
        case .sevenDays: return "7 ימים אחרונים"
        case .thirtyDays: return "30 ימים אחרונים"
        case .allTime: return "כל הזמן"
        }
    }
    var cutoffDate: Date? {
        switch self {
        case .sevenDays: return Calendar.current.date(byAdding: .day, value: -7, to: Date())
        case .thirtyDays: return Calendar.current.date(byAdding: .day, value: -30, to: Date())
        case .allTime: return nil
        }
    }
}

enum GymmiProgressTab: String, CaseIterable, Identifiable {
    case time = "Time"
    case volume = "Volume"
    case sets = "Sets"
    case calories = "Calories"
    var id: String { rawValue }
}

enum GymmiMuscleMetric: String, CaseIterable, Identifiable {
    case reps = "Reps"
    case sets = "Sets"
    case volume = "Volume"
    var id: String { rawValue }
}

struct TrendsView: View {
    @EnvironmentObject private var workoutStore: WorkoutStore
    @EnvironmentObject private var exerciseStore: ExerciseStore

    @State private var timeframe: GymmiStatsTimeframe = .sevenDays
    @State private var progressTab: GymmiProgressTab = .time
    @State private var metricMode: GymmiMuscleMetric = .reps
    @State private var showExerciseLibrary = false

    private var filteredWorkouts: [Workout] {
        guard let cutoff = timeframe.cutoffDate else { return workoutStore.workouts }
        return workoutStore.workouts.filter { $0.date >= cutoff }
    }

    private var totalDuration: TimeInterval { filteredWorkouts.reduce(0) { $0 + $1.duration } }
    private var totalCalories: Int { Int(filteredWorkouts.reduce(0) { $0 + ($1.activeCalories ?? 0) }) }
    private var totalReps: Int { filteredWorkouts.reduce(0) { $0 + $1.totalReps } }
    private var totalSets: Int { filteredWorkouts.reduce(0) { $0 + $1.completedSets } }
    private var totalVolumeKg: Double { filteredWorkouts.reduce(0) { $0 + $1.totalVolumeKg } }

    private var dateRangeLabel: String {
        let end = Date()
        let start = timeframe.cutoffDate ?? (workoutStore.workouts.map(\.date).min() ?? Calendar.current.date(byAdding: .day, value: -6, to: end)!)
        let df = DateFormatter()
        df.dateFormat = "d MMM"
        return "\(df.string(from: start)) - \(df.string(from: end))"
    }

    /// Bars bucketed by the selected timeframe: daily for 7 days,
    /// 3-day buckets for 30 days, monthly for all time.
    private var progressBars: [(label: String, value: Double)] {
        let cal = Calendar.current
        let buckets: [(start: Date, end: Date, label: String)]
        switch timeframe {
        case .sevenDays:
            let df = DateFormatter(); df.dateFormat = "EEE"
            buckets = (0..<7).reversed().compactMap { offset in
                guard let day = cal.date(byAdding: .day, value: -offset, to: Date()) else { return nil }
                let start = cal.startOfDay(for: day)
                guard let end = cal.date(byAdding: .day, value: 1, to: start) else { return nil }
                return (start, end, df.string(from: day))
            }
        case .thirtyDays:
            let df = DateFormatter(); df.dateFormat = "d MMM"
            buckets = (0..<10).reversed().compactMap { offset in
                guard let endDay = cal.date(byAdding: .day, value: -offset * 3, to: Date()),
                      let start = cal.date(byAdding: .day, value: -2, to: cal.startOfDay(for: endDay)),
                      let end = cal.date(byAdding: .day, value: 3, to: start) else { return nil }
                return (start, end, df.string(from: start))
            }
        case .allTime:
            let df = DateFormatter(); df.dateFormat = "MMM"
            let currentMonth = cal.date(from: cal.dateComponents([.year, .month], from: Date())) ?? Date()
            buckets = (0..<12).reversed().compactMap { offset in
                guard let start = cal.date(byAdding: .month, value: -offset, to: currentMonth),
                      let end = cal.date(byAdding: .month, value: 1, to: start) else { return nil }
                return (start, end, df.string(from: start))
            }
        }
        return buckets.map { bucket in
            let inBucket = workoutStore.workouts.filter {
                $0.date >= bucket.start && $0.date < bucket.end
            }
            let val: Double
            switch progressTab {
            case .time: val = inBucket.reduce(0) { $0 + $1.duration / 60.0 }
            case .volume: val = inBucket.reduce(0) { $0 + $1.totalVolumeKg }
            case .sets: val = Double(inBucket.reduce(0) { $0 + $1.completedSets })
            case .calories: val = inBucket.reduce(0) { $0 + ($1.activeCalories ?? 0) }
            }
            return (label: bucket.label, value: val)
        }
    }

    private var radarEntries: [(label: String, value: Double)] {
        let focusGroups: [GymmiMuscleGroup] = [.back, .shoulders, .core, .chest, .biceps, .quads]
        var totals: [GymmiMuscleGroup: Double] = [:]
        for w in filteredWorkouts {
            for entry in w.entries {
                guard let ex = exerciseStore.exercise(slug: entry.exerciseSlug) else { continue }
                let groups = Set(ex.primaryMuscles.compactMap { GymmiMuscleGroup.map(raw: $0) })
                guard !groups.isEmpty else { continue }
                for set in entry.sets where set.completed && set.kind.countsTowardVolume {
                    for group in groups {
                        switch metricMode {
                        case .reps: totals[group, default: 0] += Double(set.reps)
                        case .sets: totals[group, default: 0] += 1
                        case .volume:
                            totals[group, default: 0] += set.volumeKg * (entry.volumeMultiplier ?? 1)
                        }
                    }
                }
            }
        }
        return focusGroups.map { (label: workoutStore.preferHebrew ? $0.hebrewName : $0.displayName, value: totals[$0] ?? 0) }
    }

    private var practicedExercises: [Exercise] {
        let slugs = Set(workoutStore.workouts.flatMap { $0.entries.map(\.exerciseSlug) })
        return exerciseStore.exercises.filter { slugs.contains($0.slug) }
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
            .navigationTitle(workoutStore.preferHebrew ? "טרנדים" : "Trends")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showExerciseLibrary = true } label: {
                        Image(systemName: "magnifyingglass")
                    }
                }
            }
            .sheet(isPresented: $showExerciseLibrary) {
                ExerciseListView()
            }
        }
    }

    private var progressSection: some View {
        let bars = progressBars
        let maxVal = max(1, bars.map(\.value).max() ?? 1)
        let nonZero = bars.map(\.value).filter { $0 > 0 }
        let avgVal = nonZero.isEmpty ? 0 : nonZero.reduce(0, +) / Double(nonZero.count)

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(workoutStore.preferHebrew ? "התקדמות" : "Progress").font(.title3.bold())
                Spacer()
                timeframeMenu
            }
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(progressHeaderLabel).font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                    Text(progressHeadlineValue).font(.title2.monospacedDigit().bold())
                    Text(dateRangeLabel).font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                }
                ZStack(alignment: .bottom) {
                    if avgVal > 0 {
                        let ratio = min(1.0, avgVal / maxVal)
                        VStack {
                            Spacer()
                            HStack {
                                Rectangle().fill(Color.clear).frame(height: 1)
                                    .overlay(Rectangle().stroke(style: StrokeStyle(lineWidth: 1, dash: [4, 4])).foregroundStyle(GymmiTheme.textPrimary.opacity(0.28)))
                                Text("Avg.").font(.caption2.bold()).foregroundStyle(GymmiTheme.textSecondary)
                                    .padding(.horizontal, 6).padding(.vertical, 2)
                                    .background(GymmiTheme.textPrimary.opacity(0.10)).clipShape(RoundedRectangle(cornerRadius: 4))
                            }
                            .padding(.bottom, max(12, 130 * ratio))
                        }
                    }
                    HStack(alignment: .bottom, spacing: 10) {
                        ForEach(Array(bars.enumerated()), id: \.offset) { _, bar in
                            VStack(spacing: 6) {
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .fill(bar.value > 0 ? GymmiTheme.bronze : GymmiTheme.textPrimary.opacity(0.05))
                                    .frame(maxWidth: .infinity)
                                    .frame(height: bar.value > 0 ? max(10, 130 * (bar.value / maxVal)) : 4)
                                Text(bar.label).font(.caption2).foregroundStyle(GymmiTheme.textSecondary)
                            }
                        }
                    }
                }
                .frame(height: 162)

                HStack(spacing: 8) {
                    ForEach(GymmiProgressTab.allCases) { tab in
                        let isSelected = progressTab == tab
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) { progressTab = tab }
                        } label: {
                            Text(tab.rawValue).font(.caption.bold())
                                .frame(maxWidth: .infinity).padding(.vertical, 9)
                                .background(isSelected ? GymmiTheme.textPrimary : GymmiTheme.textPrimary.opacity(0.08))
                                .foregroundStyle(isSelected ? GymmiTheme.background : GymmiTheme.textPrimary)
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
        case .time: return workoutStore.preferHebrew ? "זמן כולל" : "Total Time"
        case .volume: return workoutStore.preferHebrew ? "נפח כולל" : "Total Volume"
        case .sets: return workoutStore.preferHebrew ? "סה״כ סטים" : "Total Sets"
        case .calories: return workoutStore.preferHebrew ? "קלוריות" : "Total Calories"
        }
    }

    private var progressHeadlineValue: String {
        switch progressTab {
        case .time:
            let total = Int(totalDuration)
            return "\(total / 3600) hr \((total % 3600) / 60) min"
        case .volume: return workoutStore.weightUnit.format(totalVolumeKg)
        case .sets: return "\(totalSets)"
        case .calories: return "\(totalCalories.formatted()) kcal"
        }
    }

    private var exerciseLibraryButton: some View {
        Button { showExerciseLibrary = true } label: {
            Label(workoutStore.preferHebrew ? "ספריית תרגילים" : "Exercise Library", systemImage: "magnifyingglass")
                .font(.headline)
                .padding(.horizontal, 24).padding(.vertical, 14)
                .background(GymmiTheme.surface)
                .foregroundStyle(GymmiTheme.textPrimary)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(GymmiTheme.border, lineWidth: 1))
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private var statsSection: some View {
        let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(workoutStore.preferHebrew ? "סטטיסטיקות" : "Stats").font(.title3.bold())
                Spacer()
                timeframeMenu
            }
            LazyVGrid(columns: columns, spacing: 12) {
                statCard(icon: "dumbbell.fill", label: workoutStore.preferHebrew ? "אימונים" : "Workouts", value: "\(filteredWorkouts.count)")
                statCard(icon: "bolt.fill", label: workoutStore.preferHebrew ? "זמן כולל" : "Time Logged", value: GymmiTheme.formatCompactDuration(totalDuration))
                statCard(icon: "flame.fill", label: workoutStore.preferHebrew ? "קלוריות" : "Calories", value: "\(totalCalories.formatted())")
                statCard(icon: "arrow.left.arrow.right", label: workoutStore.preferHebrew ? "חזרות" : "Reps", value: "\(totalReps.formatted())")
            }
            statCard(icon: "scalemass.fill", label: workoutStore.preferHebrew ? "נפח כולל" : "Volume Lifted", value: workoutStore.weightUnit.format(totalVolumeKg))
        }
    }

    private var muscleGroupsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(workoutStore.preferHebrew ? "קבוצות שרירים" : "Muscle Groups").font(.title3.bold())
                Spacer()
                timeframeMenu
            }
            Picker("", selection: $metricMode) {
                ForEach(GymmiMuscleMetric.allCases) { mode in Text(mode.rawValue).tag(mode) }
            }
            .pickerStyle(.segmented)
            MuscleRadarChart(entries: radarEntries).padding(.top, 6)
        }
        .gymmiCard()
    }

    private var exerciseStatsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(workoutStore.preferHebrew ? "סטטיסטיקות תרגילים" : "Exercise Stats").font(.title3.bold())
                Spacer()
                Button(workoutStore.preferHebrew ? "הכל" : "View All") { showExerciseLibrary = true }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GymmiTheme.textSecondary)
            }
            VStack(spacing: 0) {
                if practicedExercises.isEmpty {
                    Text(workoutStore.preferHebrew
                         ? "עדיין אין תרגילים שבוצעו. רשום אימון כדי לראות סטטיסטיקות."
                         : "No practiced exercises yet. Log a workout to see stats.")
                        .font(.subheadline).foregroundStyle(GymmiTheme.textSecondary)
                        .padding(.vertical, 14)
                }
                ForEach(Array(practicedExercises.prefix(8).enumerated()), id: \.element.id) { idx, exercise in
                    NavigationLink {
                        ExerciseDetailView(exercise: exercise)
                    } label: {
                        HStack(spacing: 12) {
                            ExerciseThumbnailView(slug: exercise.slug, size: 44)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(exercise.name).font(.body.weight(.medium)).foregroundStyle(GymmiTheme.textPrimary)
                                Text(exerciseStatLine(exercise))
                                    .font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(GymmiTheme.textTertiary)
                        }
                        .padding(.vertical, 10)
                    }
                    if idx < min(practicedExercises.count, 8) - 1 { Divider().overlay(GymmiTheme.border) }
                }
            }
            .padding(.horizontal, 16)
            .background(GymmiTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(GymmiTheme.border, lineWidth: 1))
        }
    }

    private func exerciseStatLine(_ exercise: Exercise) -> String {
        let r = workoutStore.records(slug: exercise.slug)
        var parts: [String] = []
        if r.maxWeightKg > 0 {
            parts.append((workoutStore.preferHebrew ? "שיא " : "PR ")
                         + workoutStore.weightUnit.format(r.maxWeightKg))
        }
        if r.estimatedOneRepMaxKg > 0 {
            parts.append("1RM ~" + workoutStore.weightUnit.format(r.estimatedOneRepMaxKg))
        }
        if r.maxReps > 0 && r.maxWeightKg == 0 {
            parts.append("\(r.maxReps) " + (workoutStore.preferHebrew ? "חזרות" : "reps"))
        }
        if let last = r.lastPerformedAt {
            parts.append(last.formatted(date: .abbreviated, time: .omitted))
        }
        return parts.joined(separator: " · ")
    }

    private var timeframeMenu: some View {
        Picker("", selection: $timeframe) {
            ForEach(GymmiStatsTimeframe.allCases) { tf in
                Text(workoutStore.preferHebrew ? tf.hebrewLabel : tf.rawValue).tag(tf)
            }
        }
        .pickerStyle(.menu).tint(GymmiTheme.textPrimary)
        .padding(.horizontal, 12).padding(.vertical, 6)
        .background(GymmiTheme.surface).clipShape(Capsule())
    }

    private func statCard(icon: String, label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(label, systemImage: icon).font(.caption.weight(.semibold)).foregroundStyle(GymmiTheme.bronze)
            Text(value).font(.title2.monospacedDigit().bold()).foregroundStyle(GymmiTheme.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .gymmiCard()
    }
}
