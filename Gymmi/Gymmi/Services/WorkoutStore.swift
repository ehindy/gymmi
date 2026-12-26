import Foundation

/// שמירת אימונים, תבניות והגדרות מקומית בתיקיית Documents.
@MainActor
final class WorkoutStore: ObservableObject {
    @Published var workouts: [Workout] = [] { didSet { save() } }
    @Published var templates: [WorkoutTemplate] = WorkoutTemplate.defaults { didSet { saveTemplates() } }

    @Published var weightUnit: WeightUnit = .kg { didSet { savePrefs() } }
    @Published var distanceUnit: String = "Km" { didSet { savePrefs() } }
    @Published var startWeekOnSunday: Bool = true { didSet { savePrefs() } }
    @Published var preferHebrew: Bool = false { didSet { savePrefs() } }
    @Published var defaultRestSeconds: Int = 90 { didSet { savePrefs() } }
    @Published var weeklyMinutesGoal: Int = 100 { didSet { savePrefs() } }
    @Published var profileDisplayName: String = "Gymmi Athlete" { didSet { savePrefs() } }
    @Published var profileHandle: String = "@gymmi" { didSet { savePrefs() } }
    @Published var favoriteSlugs: Set<String> = [] { didSet { savePrefs() } }
    @Published var excludedSlugs: Set<String> = [] { didSet { savePrefs() } }
    @Published var theme: AppTheme = .dark { didSet { savePrefs() } }
    @Published var hapticsEnabled: Bool = true {
        didSet { GymmiHaptics.enabled = hapticsEnabled; savePrefs() }
    }
    @Published var restAlarmEnabled: Bool = true { didSet { savePrefs() } }
    @Published var workoutReminderEnabled: Bool = false { didSet { savePrefs(); rescheduleReminder() } }
    @Published var reminderHour: Int = 18 { didSet { savePrefs(); rescheduleReminder() } }
    @Published var reminderMinute: Int = 0 { didSet { savePrefs(); rescheduleReminder() } }

    var distanceUnitValue: DistanceUnit {
        get { distanceUnit.lowercased() == "mi" ? .mi : .km }
        set { distanceUnit = newValue.label }
    }

    private var docsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    private var fileURL: URL { docsURL.appendingPathComponent("workouts.json") }
    private var templatesURL: URL { docsURL.appendingPathComponent("templates.json") }
    private var prefsURL: URL { docsURL.appendingPathComponent("gymmi_prefs.json") }

    private struct Prefs: Codable {
        var weightUnit: WeightUnit = .kg
        var distanceUnit: String = "Km"
        var startWeekOnSunday: Bool = true
        var preferHebrew: Bool = false
        var defaultRestSeconds: Int = 90
        var weeklyMinutesGoal: Int = 100
        var profileDisplayName: String = "Gymmi Athlete"
        var profileHandle: String = "@gymmi"
        var favoriteSlugs: [String] = []
        var excludedSlugs: [String] = []
        var theme: AppTheme = .dark
        var hapticsEnabled: Bool = true
        var restAlarmEnabled: Bool = true
        var workoutReminderEnabled: Bool = false
        var reminderHour: Int = 18
        var reminderMinute: Int = 0

        enum CodingKeys: String, CodingKey {
            case weightUnit, distanceUnit, startWeekOnSunday, preferHebrew
            case defaultRestSeconds, weeklyMinutesGoal, profileDisplayName
            case profileHandle, favoriteSlugs, excludedSlugs, theme
            case hapticsEnabled, restAlarmEnabled, workoutReminderEnabled
            case reminderHour, reminderMinute
        }

        init() {}

        // Tolerant decoding: prefs files written by older builds miss
        // newer keys and must not reset the user's settings.
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            weightUnit = try c.decodeIfPresent(WeightUnit.self, forKey: .weightUnit) ?? .kg
            distanceUnit = try c.decodeIfPresent(String.self, forKey: .distanceUnit) ?? "Km"
            startWeekOnSunday = try c.decodeIfPresent(Bool.self, forKey: .startWeekOnSunday) ?? true
            preferHebrew = try c.decodeIfPresent(Bool.self, forKey: .preferHebrew) ?? false
            defaultRestSeconds = try c.decodeIfPresent(Int.self, forKey: .defaultRestSeconds) ?? 90
            weeklyMinutesGoal = try c.decodeIfPresent(Int.self, forKey: .weeklyMinutesGoal) ?? 100
            profileDisplayName = try c.decodeIfPresent(String.self, forKey: .profileDisplayName) ?? "Gymmi Athlete"
            profileHandle = try c.decodeIfPresent(String.self, forKey: .profileHandle) ?? "@gymmi"
            favoriteSlugs = try c.decodeIfPresent([String].self, forKey: .favoriteSlugs) ?? []
            excludedSlugs = try c.decodeIfPresent([String].self, forKey: .excludedSlugs) ?? []
            theme = try c.decodeIfPresent(AppTheme.self, forKey: .theme) ?? .dark
            hapticsEnabled = try c.decodeIfPresent(Bool.self, forKey: .hapticsEnabled) ?? true
            restAlarmEnabled = try c.decodeIfPresent(Bool.self, forKey: .restAlarmEnabled) ?? true
            workoutReminderEnabled = try c.decodeIfPresent(Bool.self, forKey: .workoutReminderEnabled) ?? false
            reminderHour = try c.decodeIfPresent(Int.self, forKey: .reminderHour) ?? 18
            reminderMinute = try c.decodeIfPresent(Int.self, forKey: .reminderMinute) ?? 0
        }
    }

    init() {
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode([Workout].self, from: data) {
            workouts = decoded
        }
        if let data = try? Data(contentsOf: templatesURL),
           let decoded = try? JSONDecoder().decode([WorkoutTemplate].self, from: data),
           !decoded.isEmpty {
            templates = decoded
        }
        if let data = try? Data(contentsOf: prefsURL),
           let prefs = try? JSONDecoder().decode(Prefs.self, from: data) {
            weightUnit = prefs.weightUnit
            distanceUnit = prefs.distanceUnit
            startWeekOnSunday = prefs.startWeekOnSunday
            preferHebrew = prefs.preferHebrew
            defaultRestSeconds = prefs.defaultRestSeconds
            weeklyMinutesGoal = prefs.weeklyMinutesGoal
            profileDisplayName = prefs.profileDisplayName
            profileHandle = prefs.profileHandle
            favoriteSlugs = Set(prefs.favoriteSlugs)
            excludedSlugs = Set(prefs.excludedSlugs)
            theme = prefs.theme
            hapticsEnabled = prefs.hapticsEnabled
            restAlarmEnabled = prefs.restAlarmEnabled
            workoutReminderEnabled = prefs.workoutReminderEnabled
            reminderHour = prefs.reminderHour
            reminderMinute = prefs.reminderMinute
        }
        // App is English-only; keep the field for legacy prefs compatibility.
        preferHebrew = false
        GymmiHaptics.enabled = hapticsEnabled
    }

    private func rescheduleReminder() {
        NotificationManager.shared.scheduleWorkoutReminder(
            enabled: workoutReminderEnabled, hour: reminderHour,
            minute: reminderMinute, hebrew: preferHebrew)
    }

    private func save() {
        if let data = try? JSONEncoder().encode(workouts) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

    private func saveTemplates() {
        if let data = try? JSONEncoder().encode(templates) {
            try? data.write(to: templatesURL, options: .atomic)
        }
    }

    private func savePrefs() {
        var prefs = Prefs()
        prefs.weightUnit = weightUnit
        prefs.distanceUnit = distanceUnit
        prefs.startWeekOnSunday = startWeekOnSunday
        prefs.preferHebrew = preferHebrew
        prefs.defaultRestSeconds = defaultRestSeconds
        prefs.weeklyMinutesGoal = weeklyMinutesGoal
        prefs.profileDisplayName = profileDisplayName
        prefs.profileHandle = profileHandle
        prefs.favoriteSlugs = Array(favoriteSlugs).sorted()
        prefs.excludedSlugs = Array(excludedSlugs).sorted()
        prefs.theme = theme
        prefs.hapticsEnabled = hapticsEnabled
        prefs.restAlarmEnabled = restAlarmEnabled
        prefs.workoutReminderEnabled = workoutReminderEnabled
        prefs.reminderHour = reminderHour
        prefs.reminderMinute = reminderMinute
        if let data = try? JSONEncoder().encode(prefs) {
            try? data.write(to: prefsURL, options: .atomic)
        }
    }

    // MARK: - Workout CRUD
    @discardableResult
    func startWorkout(title: String = "Workout", kind: WorkoutKind = .strength) -> Workout {
        let workout = Workout(title: title, kind: kind)
        workouts.insert(workout, at: 0)
        return workout
    }

    @discardableResult
    func startWorkout(from template: WorkoutTemplate, exerciseStore: ExerciseStore? = nil) -> Workout {
        // Superset groups in the template become shared superset ids.
        var groupIds: [Int: UUID] = [:]
        let entries = template.items.map { item -> WorkoutEntry in
            let exercise = exerciseStore?.exercise(slug: item.exerciseSlug)
            let sets = (0..<max(1, item.targetSets)).map { _ -> WorkoutSet in
                var set: WorkoutSet
                if let exercise {
                    set = prefillSet(for: exercise)
                } else {
                    set = WorkoutSet()
                }
                if let targetWeight = item.targetWeightKg { set.weightKg = targetWeight }
                set.reps = item.targetReps
                if let seconds = item.targetSeconds {
                    set.durationSeconds = TimeInterval(seconds)
                }
                if let meters = item.targetDistanceMeters {
                    set.distanceMeters = meters
                }
                set.completed = false
                return set
            }
            var entry = WorkoutEntry(exerciseSlug: item.exerciseSlug, exerciseName: item.exerciseName, sets: sets)
            entry.volumeMultiplier = exercise?.doubleWeightMultiplier
            if let group = item.supersetGroup {
                if groupIds[group] == nil { groupIds[group] = UUID() }
                entry.supersetId = groupIds[group]
            }
            return entry
        }
        let workout = Workout(
            title: template.name,
            kind: .strength,
            date: Date(),
            entries: entries,
            sourceTemplateName: template.name
        )
        workouts.insert(workout, at: 0)
        return workout
    }

    func update(_ workout: Workout) {
        guard let idx = workouts.firstIndex(where: { $0.id == workout.id }) else { return }
        workouts[idx] = workout
    }

    func updateNotes(for workoutId: UUID, notes: String) {
        guard let idx = workouts.firstIndex(where: { $0.id == workoutId }) else { return }
        workouts[idx].notes = notes
    }

    func delete(_ workout: Workout) {
        workouts.removeAll { $0.id == workout.id }
    }

    func deleteTemplate(id: UUID) {
        templates.removeAll { $0.id == id }
    }

    func addTemplate(_ template: WorkoutTemplate) {
        templates.insert(template, at: 0)
    }

    func updateTemplate(_ template: WorkoutTemplate) {
        guard let idx = templates.firstIndex(where: { $0.id == template.id }) else { return }
        templates[idx] = template
    }

    @discardableResult
    func duplicateTemplate(_ template: WorkoutTemplate) -> WorkoutTemplate {
        var copy = template
        copy.id = UUID()
        copy.name = template.name + (preferHebrew ? " (עותק)" : " (Copy)")
        copy.createdAt = Date()
        templates.insert(copy, at: 0)
        return copy
    }

    /// Save a logged workout as a reusable template.
    @discardableResult
    func saveAsTemplate(_ workout: Workout, name: String? = nil) -> WorkoutTemplate {
        var groupNumbers: [UUID: Int] = [:]
        let items = workout.entries.map { entry -> WorkoutTemplateItem in
            let working = entry.sets.filter { $0.kind.countsTowardVolume }
            let first = working.first ?? entry.sets.first
            var item = WorkoutTemplateItem(
                exerciseSlug: entry.exerciseSlug,
                exerciseName: entry.exerciseName,
                targetSets: max(1, working.count),
                targetReps: first?.reps ?? 10)
            item.targetWeightKg = first?.weightKg
            if let seconds = first?.durationSeconds { item.targetSeconds = Int(seconds) }
            item.targetDistanceMeters = first?.distanceMeters
            if let supersetId = entry.supersetId {
                if groupNumbers[supersetId] == nil {
                    groupNumbers[supersetId] = groupNumbers.count + 1
                }
                item.supersetGroup = groupNumbers[supersetId]
            }
            return item
        }
        let template = WorkoutTemplate(
            name: name ?? workout.title,
            subtitle: preferHebrew ? "נשמר מאימון" : "Saved from workout",
            estimatedMinutes: max(15, Int(workout.duration / 60)),
            items: items,
            createdAt: Date())
        templates.insert(template, at: 0)
        return template
    }

    /// Generate a real local workout (rule-based; see WorkoutGenerator).
    @discardableResult
    func generateWorkout(options: WorkoutGeneratorOptions, exerciseStore: ExerciseStore) -> Workout {
        let workout = WorkoutGenerator.generate(
            options: options, exerciseStore: exerciseStore, workoutStore: self)
        workouts.insert(workout, at: 0)
        return workout
    }

    // MARK: - Favorites / excluded

    func isFavorite(_ slug: String) -> Bool { favoriteSlugs.contains(slug) }
    func toggleFavorite(_ slug: String) {
        if favoriteSlugs.contains(slug) { favoriteSlugs.remove(slug) }
        else { favoriteSlugs.insert(slug) }
    }
    func isExcluded(_ slug: String) -> Bool { excludedSlugs.contains(slug) }
    func toggleExcluded(_ slug: String) {
        if excludedSlugs.contains(slug) { excludedSlugs.remove(slug) }
        else { excludedSlugs.insert(slug) }
    }

    // MARK: - Exercise history, PRs, prefill

    /// How many workouts include each exercise slug (familiarity).
    func exerciseUseCounts() -> [String: Int] {
        var counts: [String: Int] = [:]
        for workout in workouts {
            for slug in Set(workout.entries.map(\.exerciseSlug)) {
                counts[slug, default: 0] += 1
            }
        }
        return counts
    }

    /// Past performances of one exercise, newest first.
    func exerciseHistory(slug: String) -> [(workout: Workout, entry: WorkoutEntry)] {
        workouts
            .sorted { $0.date > $1.date }
            .compactMap { workout in
                workout.entries.first { $0.exerciseSlug == slug }
                    .map { (workout: workout, entry: $0) }
            }
    }

    struct ExerciseRecords {
        var maxWeightKg: Double = 0
        var maxReps: Int = 0
        var maxDurationSeconds: Double = 0
        var maxDistanceMeters: Double = 0
        var bestSetVolumeKg: Double = 0
        var estimatedOneRepMaxKg: Double = 0
        var totalCompletedSets: Int = 0
        var lastPerformedAt: Date?
    }

    /// Personal records + estimated 1RM (Epley) from the local log.
    func records(slug: String) -> ExerciseRecords {
        var result = ExerciseRecords()
        for (workout, entry) in exerciseHistory(slug: slug) {
            let done = entry.sets.filter { $0.completed && $0.kind.countsTowardVolume }
            guard !done.isEmpty else { continue }
            if result.lastPerformedAt == nil { result.lastPerformedAt = workout.date }
            result.totalCompletedSets += done.count
            for set in done {
                result.maxWeightKg = max(result.maxWeightKg, set.weightKg)
                result.maxReps = max(result.maxReps, set.reps)
                result.maxDurationSeconds = max(result.maxDurationSeconds, set.durationSeconds ?? 0)
                result.maxDistanceMeters = max(result.maxDistanceMeters, set.distanceMeters ?? 0)
                result.bestSetVolumeKg = max(
                    result.bestSetVolumeKg,
                    set.volumeKg * (entry.volumeMultiplier ?? 1))
                if set.weightKg > 0 && set.reps > 0 {
                    // Epley: 1RM = w * (1 + reps/30)
                    let estimate = set.weightKg * (1 + Double(min(set.reps, 30)) / 30)
                    result.estimatedOneRepMaxKg = max(result.estimatedOneRepMaxKg, estimate)
                }
            }
        }
        return result
    }

    /// Most recent completed sets for an exercise (for prefill and
    /// "previous performance" display).
    func lastPerformance(slug: String, excludingWorkoutId: UUID? = nil) -> [WorkoutSet] {
        for (workout, entry) in exerciseHistory(slug: slug) {
            if let excludingWorkoutId, workout.id == excludingWorkoutId { continue }
            let done = entry.sets.filter { $0.completed && $0.kind.countsTowardVolume }
            if !done.isEmpty { return done }
        }
        return []
    }

    /// A new set prefilled from the previous performance of this
    /// exercise, else from the library default weight (lbs) and a
    /// metric-appropriate target. Behaviour: "remembers
    /// previously used weights"; defaults before any history exists.
    func prefillSet(for exercise: Exercise, excludingWorkoutId: UUID? = nil) -> WorkoutSet {
        if let last = lastPerformance(slug: exercise.slug, excludingWorkoutId: excludingWorkoutId).last {
            var set = WorkoutSet(
                weightKg: last.weightKg,
                reps: last.reps,
                completed: false,
                restSeconds: last.restSeconds,
                durationSeconds: last.durationSeconds,
                distanceMeters: last.distanceMeters)
            if exercise.isTimePrimary && set.durationSeconds == nil { set.durationSeconds = 45 }
            if exercise.isDistancePrimary && set.distanceMeters == nil { set.distanceMeters = 40 }
            if exercise.isRepsPrimary && set.reps == 0 { set.reps = 10 }
            return set
        }
        var set = WorkoutSet(weightKg: exercise.defaultWeightKg, reps: 10, completed: false)
        if exercise.isTimePrimary {
            set.reps = 0
            set.durationSeconds = 45
        }
        if exercise.isDistancePrimary {
            set.reps = 0
            set.distanceMeters = 40
        }
        if !exercise.allowsExternalWeight { set.weightKg = 0 }
        return set
    }

    /// Rough calorie estimate from calC when no measured value exists.
    /// The exact formula is not recoverable; this is Gymmi's labelled
    /// estimate only (coefficient x work units).
    func estimatedCalories(for workout: Workout, exerciseStore: ExerciseStore) -> Double {
        var total = 0.0
        for entry in workout.entries {
            guard let exercise = exerciseStore.exercise(slug: entry.exerciseSlug) else { continue }
            let coeff = exercise.calorieCoefficientValue
            for set in entry.sets where set.completed && set.kind.countsTowardVolume {
                if set.reps > 0 {
                    total += coeff * Double(set.reps) * 0.6
                } else if let seconds = set.durationSeconds, seconds > 0 {
                    total += coeff * (seconds / 60) * 6
                } else if let meters = set.distanceMeters, meters > 0 {
                    total += coeff * meters * 0.05
                }
            }
        }
        return total
    }

    // MARK: - Active workout (Siri / Shortcuts)

    var activeWorkout: Workout? {
        workouts.filter { $0.finishedAt == nil }
            .max { $0.date < $1.date }
    }

    /// Log the next uncompleted set of the active workout.
    /// Returns a human-readable result for the Siri dialog.
    func logNextSetFromShortcut() -> String {
        guard var workout = activeWorkout else {
            return preferHebrew ? "אין אימון פעיל ב־Gymmi." : "No active Gymmi workout."
        }
        for entryIndex in workout.entries.indices {
            if let setIndex = workout.entries[entryIndex].sets.firstIndex(where: { !$0.completed }) {
                workout.entries[entryIndex].sets[setIndex].completed = true
                update(workout)
                if restAlarmEnabled {
                    NotificationManager.shared.scheduleRestEnd(
                        after: defaultRestSeconds, hebrew: preferHebrew)
                }
                let name = workout.entries[entryIndex].exerciseName
                return preferHebrew
                    ? "נרשם סט של \(name). מנוחה של \(defaultRestSeconds) שניות."
                    : "Logged a set of \(name). Resting \(defaultRestSeconds) seconds."
            }
        }
        return preferHebrew
            ? "כל הסטים באימון הפעיל כבר נרשמו."
            : "All sets in the active workout are already logged."
    }

    func endActiveWorkoutFromShortcut() -> String {
        guard var workout = activeWorkout else {
            return preferHebrew ? "אין אימון פעיל ב־Gymmi." : "No active Gymmi workout."
        }
        workout.finishedAt = Date()
        update(workout)
        NotificationManager.shared.cancelRestEnd()
        let start = workout.date
        let end = workout.finishedAt ?? Date()
        Task { _ = await HealthKitManager.shared.saveStrengthWorkout(start: start, end: end) }
        return preferHebrew ? "האימון ב־Gymmi הסתיים ונשמר." : "Your Gymmi workout has been saved."
    }

    func startWorkoutFromShortcut() -> String {
        if let active = activeWorkout {
            return preferHebrew
                ? "כבר יש אימון פעיל ב־Gymmi: \(active.title)."
                : "A Gymmi workout is already active: \(active.title)."
        }
        _ = startWorkout(title: preferHebrew ? "אימון כוח" : "Strength Workout")
        return preferHebrew ? "מתחיל אימון ב־Gymmi." : "Starting your Gymmi workout."
    }

    // MARK: - Calendar, Streak & Recovery
    var currentWeekInterval: DateInterval {
        var cal = Calendar.current
        cal.firstWeekday = startWeekOnSunday ? 1 : 2
        return cal.dateInterval(of: .weekOfYear, for: Date()) ?? DateInterval(start: Date(), duration: 7 * 86400)
    }

    var currentWeekDays: [Date] {
        let cal = Calendar.current
        let start = currentWeekInterval.start
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
    }

    var weeklyActiveMinutes: Int {
        let interval = currentWeekInterval
        let seconds = workouts
            .filter { $0.date >= interval.start && $0.date < interval.end }
            .reduce(0.0) { $0 + $1.duration }
        return Int((seconds / 60.0).rounded())
    }

    var currentWeekStreak: Int {
        guard !workouts.isEmpty else { return 0 }
        var cal = Calendar.current
        cal.firstWeekday = startWeekOnSunday ? 1 : 2
        var streak = 0
        var weekStart = currentWeekInterval.start

        for weekOffset in 0..<104 {
            guard let weekEnd = cal.date(byAdding: .day, value: 7, to: weekStart) else { break }
            let hasWorkout = workouts.contains { $0.date >= weekStart && $0.date < weekEnd }
            if hasWorkout {
                streak += 1
            } else if weekOffset == 0 {
                // Allow skipping only the current week if no workout logged yet this week.
                if let prev = cal.date(byAdding: .day, value: -7, to: weekStart) {
                    weekStart = prev
                    continue
                }
                break
            } else {
                break
            }
            guard let prev = cal.date(byAdding: .day, value: -7, to: weekStart) else { break }
            weekStart = prev
        }
        return streak
    }

    func workouts(on day: Date) -> [Workout] {
        let cal = Calendar.current
        return workouts.filter { cal.isDate($0.date, inSameDayAs: day) }
    }

    func recoveryStatuses(using exerciseStore: ExerciseStore) -> [MuscleRecoveryStatus] {
        let now = Date()
        let cutoff = now.addingTimeInterval(-7 * 24 * 3600)
        var lastTrained: [GymmiMuscleGroup: Date] = [:]
        var weeklySets: [GymmiMuscleGroup: Int] = [:]
        var fatigue: [GymmiMuscleGroup: Double] = [:]

        for workout in workouts where workout.date >= cutoff {
            for entry in workout.entries {
                let doneCount = entry.sets.filter { $0.completed && $0.kind.countsTowardVolume }.count
                guard doneCount > 0, let ex = exerciseStore.exercise(slug: entry.exerciseSlug) else { continue }
                let elapsedHours = max(0, now.timeIntervalSince(workout.date) / 3600.0)

                for raw in ex.primaryMuscles {
                    guard let group = GymmiMuscleGroup.map(raw: raw) else { continue }
                    if lastTrained[group] == nil || workout.date > lastTrained[group]! {
                        lastTrained[group] = workout.date
                    }
                    weeklySets[group, default: 0] += doneCount
                    let decay = max(0, 1.0 - (elapsedHours / group.recoveryHours))
                    fatigue[group, default: 0] += Double(doneCount) * 0.12 * decay
                }
                for raw in ex.secondaryMuscles {
                    guard let group = GymmiMuscleGroup.map(raw: raw) else { continue }
                    let decay = max(0, 1.0 - (elapsedHours / group.recoveryHours))
                    fatigue[group, default: 0] += Double(doneCount) * 0.06 * decay
                }
            }
        }

        return GymmiMuscleGroup.allCases.map { muscle in
            let load = fatigue[muscle] ?? 0
            return MuscleRecoveryStatus(
                muscle: muscle,
                recoveryFraction: max(0.0, min(1.0, 1.0 - load)),
                lastTrainedAt: lastTrained[muscle],
                weeklySets: weeklySets[muscle] ?? 0
            )
        }
    }

    func volumeHistory(for title: String) -> [Double] {
        workouts
            .filter { $0.title == title }
            .sorted { $0.date < $1.date }
            .suffix(6)
            .map(\.totalVolumeKg)
    }

    // MARK: - Apple Watch data -> workout log
    //
    // Watch metrics/sets/end events are persisted into the active workout
    // (created on the fly for watch-only workouts) so heart rate, calories,
    // reps and sets survive in history instead of living only in memory.

    private func activeWatchWorkoutIndex(startedAt: Date) -> Int {
        if let idx = workouts.indices
            .filter({ workouts[$0].finishedAt == nil && abs(workouts[$0].date.timeIntervalSince(startedAt)) < 12 * 3600 })
            .max(by: { workouts[$0].date < workouts[$1].date }) {
            return idx
        }
        let workout = Workout(title: "Watch Workout", kind: .strength, date: startedAt)
        workouts.insert(workout, at: 0)
        return 0
    }

    private func entryIndex(in workout: inout Workout, slug: String) -> Int {
        if let idx = workout.entries.firstIndex(where: { $0.exerciseSlug == slug }) { return idx }
        workout.entries.append(WorkoutEntry(
            exerciseSlug: slug,
            exerciseName: Exercise.displayName(for: slug),
            sets: []))
        return workout.entries.count - 1
    }

    func applyWatchMetrics(_ metrics: WatchLiveMetrics) {
        let startedAt = metrics.timestamp.addingTimeInterval(-max(0, metrics.elapsedSeconds))
        let idx = activeWatchWorkoutIndex(startedAt: startedAt)
        var workout = workouts[idx]
        let before = workout

        if metrics.heartRateBPM > 0 {
            let last = workout.heartRateSamples.last
            if last == nil || metrics.timestamp.timeIntervalSince(last!.timestamp) >= 4 {
                workout.heartRateSamples.append(
                    HeartRateSample(timestamp: metrics.timestamp, bpm: metrics.heartRateBPM))
            }
            workout.averageHeartRate = workout.realAverageHeartRate
            workout.maxHeartRate = workout.realMaxHeartRate
        }
        if metrics.activeEnergyKcal > 0 {
            workout.activeCalories = max(workout.activeCalories ?? 0, metrics.activeEnergyKcal)
        }
        if let slug = metrics.currentExerciseSlug, metrics.currentReps > 0 {
            let eIdx = entryIndex(in: &workout, slug: slug)
            if let lastIdx = workout.entries[eIdx].sets.indices.last,
               !workout.entries[eIdx].sets[lastIdx].completed {
                workout.entries[eIdx].sets[lastIdx].reps = metrics.currentReps
            } else if workout.entries[eIdx].sets.last?.completed != false {
                workout.entries[eIdx].sets.append(
                    WorkoutSet(reps: metrics.currentReps, completed: false))
            }
        }
        if workout != before { workouts[idx] = workout }
    }

    func applyWatchSetCompleted(exerciseSlug: String, reps: Int, setIndex: Int) {
        // Prefer an existing active workout so late-arriving setCompleted events
        // don't spawn a duplicate open "Watch Workout".
        guard let idx = workouts.indices
            .filter({ workouts[$0].finishedAt == nil })
            .max(by: { workouts[$0].date < workouts[$1].date }) else {
            return
        }
        var workout = workouts[idx]
        let eIdx = entryIndex(in: &workout, slug: exerciseSlug)
        // setIndex from the watch is a global counter across all exercises, so
        // mark the first uncompleted set of this exercise instead of indexing by setIndex.
        if let uncompleted = workout.entries[eIdx].sets.firstIndex(where: { !$0.completed }) {
            workout.entries[eIdx].sets[uncompleted].reps = reps
            workout.entries[eIdx].sets[uncompleted].completed = true
        } else {
            workout.entries[eIdx].sets.append(WorkoutSet(reps: reps, completed: true))
        }
        workouts[idx] = workout
    }

    func applyWatchWorkoutEnded(totalSets: Int, durationSeconds: Double) {
        let endedAt = Date()
        let startedAt = endedAt.addingTimeInterval(-max(0, durationSeconds))
        let idx = activeWatchWorkoutIndex(startedAt: startedAt)
        var workout = workouts[idx]
        workout.finishedAt = durationSeconds > 0
            ? workout.date.addingTimeInterval(durationSeconds)
            : endedAt
        workout.averageHeartRate = workout.realAverageHeartRate ?? workout.averageHeartRate
        workout.maxHeartRate = workout.realMaxHeartRate ?? workout.maxHeartRate
        if workout.heartRateZoneSeconds == nil {
            workout.heartRateZoneSeconds = workout.realHeartRateZoneSeconds
        }
        _ = totalSets // sets themselves arrive via setCompleted/metrics
        workouts[idx] = workout
        workouts.sort { $0.date > $1.date }
    }

    // MARK: - Excel import

    /// Imports a workouts export (.xlsx). Skips workouts already in
    /// the log (same start time + title) so re-importing is safe.
    /// Returns (imported, skipped, setsImported).
    func importWorkoutXLSX(
        _ data: Data,
        exerciseSlugByName: [String: String],
        volumeMultiplierBySlug: [String: Double] = [:]
    ) throws -> (imported: Int, skipped: Int, sets: Int) {
        let parsed = try WorkoutImport.parse(data: data, exerciseSlugByName: exerciseSlugByName)
        let existing = Set(workouts.map { "\($0.date.timeIntervalSince1970)|\($0.title)" })
        var imported: [Workout] = []
        var skipped = 0
        for var workout in parsed {
            if existing.contains("\(workout.date.timeIntervalSince1970)|\(workout.title)") {
                skipped += 1
            } else {
                for idx in workout.entries.indices {
                    if let mult = volumeMultiplierBySlug[workout.entries[idx].exerciseSlug] {
                        workout.entries[idx].volumeMultiplier = mult
                    }
                }
                imported.append(workout)
            }
        }
        workouts.append(contentsOf: imported)
        workouts.sort { $0.date > $1.date }
        return (imported.count, skipped, imported.reduce(0) { $0 + $1.totalSets })
    }

    func exportWorkoutsCSV() -> String {
        var csv = "date,workout,exercise,set,reps,weight,unit,completed\n"
        let df = ISO8601DateFormatter()
        for w in workouts {
            let dateStr = df.string(from: w.date)
            let safeTitle = w.title.replacingOccurrences(of: "\"", with: "\"\"")
            for entry in w.entries {
                let safeEx = entry.exerciseName.replacingOccurrences(of: "\"", with: "\"\"")
                for (idx, set) in entry.sets.enumerated() {
                    csv += "\(dateStr),\"\(safeTitle)\",\"\(safeEx)\",\(idx + 1),\(set.reps),\(set.weightKg),kg,\(set.completed)\n"
                }
            }
        }
        return csv
    }

    @discardableResult
    func importCSV(
        _ csvString: String,
        exerciseSlugByName: [String: String] = [:],
        volumeMultiplierBySlug: [String: Double] = [:]
    ) -> Int {
        let lines = csvString
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .split(separator: "\n", omittingEmptySubsequences: true)
            .map(String.init)
        guard lines.count >= 2 else { return 0 }
        let headers = Self.parseCSVRow(lines[0]).map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        func idx(_ names: [String]) -> Int? { names.compactMap { n in headers.firstIndex { $0 == n || $0.contains(n) } }.first }
        let dateIdx = idx(["date", "started", "time"])
        let titleIdx = idx(["workout", "title", "routine"])
        let exIdx = idx(["exercise", "name"])
        let repsIdx = idx(["reps"])
        let weightIdx = idx(["weight", "load"])
        let unitIdx = idx(["unit"])
        let completedIdx = idx(["completed"])
        guard let exIdx else { return 0 }

        var byKey: [String: Workout] = [:]
        let iso = ISO8601DateFormatter()
        for line in lines.dropFirst() {
            let cols = Self.parseCSVRow(line).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            guard exIdx < cols.count, !cols[exIdx].isEmpty else { continue }
            let d = (dateIdx.flatMap { $0 < cols.count ? iso.date(from: cols[$0]) : nil }) ?? Date()
            let title = (titleIdx.flatMap { $0 < cols.count ? cols[$0] : nil }) ?? "Imported Workout"
            let key = "\(Calendar.current.startOfDay(for: d))|\(title)"
            let exName = cols[exIdx]
            let reps = Int(repsIdx.flatMap { $0 < cols.count ? cols[$0] : nil } ?? "0") ?? 0
            let rawWeight = Double(weightIdx.flatMap { $0 < cols.count ? cols[$0] : nil } ?? "0") ?? 0
            let unit = (unitIdx.flatMap { $0 < cols.count ? cols[$0].lowercased() : nil }) ?? "kg"
            let weightKg = (unit == "lb" || unit == "lbs") ? rawWeight / 2.20462 : rawWeight
            let completed: Bool
            if let completedIdx, completedIdx < cols.count, !cols[completedIdx].isEmpty {
                completed = ["true", "1", "yes"].contains(cols[completedIdx].lowercased())
            } else {
                completed = true
            }

            let resolvedSlug = exerciseSlugByName[exName.lowercased()]
                ?? exName.lowercased().replacingOccurrences(of: " ", with: "_")
            var w = byKey[key] ?? Workout(title: title.isEmpty ? "Imported Workout" : title, date: d, finishedAt: d.addingTimeInterval(3600))
            let newSet = WorkoutSet(weightKg: weightKg, reps: reps, completed: completed)
            if let eIdx = w.entries.firstIndex(where: { $0.exerciseName == exName }) {
                w.entries[eIdx].sets.append(newSet)
            } else {
                var entry = WorkoutEntry(exerciseSlug: resolvedSlug, exerciseName: exName, sets: [newSet])
                entry.volumeMultiplier = volumeMultiplierBySlug[resolvedSlug]
                w.entries.append(entry)
            }
            byKey[key] = w
        }
        let imported = byKey.values.sorted { $0.date > $1.date }
        workouts.append(contentsOf: imported)
        workouts.sort { $0.date > $1.date }
        return imported.count
    }

    private static func parseCSVRow(_ line: String) -> [String] {
        var fields: [String] = []
        var current = ""
        var inQuotes = false
        let chars = Array(line)
        var i = 0
        while i < chars.count {
            let ch = chars[i]
            if ch == "\"" {
                if inQuotes && i + 1 < chars.count && chars[i + 1] == "\"" {
                    current.append("\"")
                    i += 1
                } else {
                    inQuotes.toggle()
                }
            } else if ch == "," && !inQuotes {
                fields.append(current)
                current = ""
            } else {
                current.append(ch)
            }
            i += 1
        }
        fields.append(current)
        return fields
    }
}
