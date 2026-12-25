import Foundation

/// שמירת אימונים, תבניות והגדרות מקומית בתיקיית Documents.
@MainActor
final class WorkoutStore: ObservableObject {
    @Published var workouts: [Workout] = [] { didSet { save() } }
    @Published var templates: [WorkoutTemplate] = WorkoutTemplate.defaults { didSet { saveTemplates() } }

    @Published var weightUnit: WeightUnit = .kg { didSet { savePrefs() } }
    @Published var distanceUnit: String = "Km" { didSet { savePrefs() } }
    @Published var startWeekOnSunday: Bool = true { didSet { savePrefs() } }
    @Published var preferHebrew: Bool = true { didSet { savePrefs() } }
    @Published var defaultRestSeconds: Int = 90 { didSet { savePrefs() } }
    @Published var weeklyMinutesGoal: Int = 100 { didSet { savePrefs() } }
    @Published var profileDisplayName: String = "Gymmi Athlete" { didSet { savePrefs() } }
    @Published var profileHandle: String = "@gymmi" { didSet { savePrefs() } }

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
        var preferHebrew: Bool = true
        var defaultRestSeconds: Int = 90
        var weeklyMinutesGoal: Int = 100
        var profileDisplayName: String = "Gymmi Athlete"
        var profileHandle: String = "@gymmi"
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
        }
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
        let prefs = Prefs(
            weightUnit: weightUnit,
            distanceUnit: distanceUnit,
            startWeekOnSunday: startWeekOnSunday,
            preferHebrew: preferHebrew,
            defaultRestSeconds: defaultRestSeconds,
            weeklyMinutesGoal: weeklyMinutesGoal,
            profileDisplayName: profileDisplayName,
            profileHandle: profileHandle
        )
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
    func startWorkout(from template: WorkoutTemplate) -> Workout {
        let entries = template.items.map { item in
            let sets = (0..<max(1, item.targetSets)).map { _ in
                WorkoutSet(weightKg: 0, reps: item.targetReps, completed: false)
            }
            return WorkoutEntry(exerciseSlug: item.exerciseSlug, exerciseName: item.exerciseName, sets: sets)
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

        for _ in 0..<104 {
            guard let weekEnd = cal.date(byAdding: .day, value: 7, to: weekStart) else { break }
            let hasWorkout = workouts.contains { $0.date >= weekStart && $0.date < weekEnd }
            if hasWorkout {
                streak += 1
            } else if streak > 0 {
                break
            } else if let prev = cal.date(byAdding: .day, value: -7, to: weekStart) {
                weekStart = prev
                continue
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
                let doneCount = entry.sets.filter { $0.completed && !$0.isWarmup }.count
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
    func importCSV(_ csvString: String) -> Int {
        let lines = csvString
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .split(separator: "\n", omittingEmptySubsequences: true)
            .map(String.init)
        guard lines.count >= 2 else { return 0 }
        let headers = lines[0].split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        func idx(_ names: [String]) -> Int? { names.compactMap { n in headers.firstIndex { $0 == n || $0.contains(n) } }.first }
        let dateIdx = idx(["date", "started", "time"])
        let titleIdx = idx(["workout", "title", "routine"])
        let exIdx = idx(["exercise", "name"])
        let repsIdx = idx(["reps"])
        let weightIdx = idx(["weight", "load"])
        guard let exIdx else { return 0 }

        var byKey: [String: Workout] = [:]
        let iso = ISO8601DateFormatter()
        for line in lines.dropFirst() {
            let cols = line.split(separator: ",", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: CharacterSet(charactersIn: " \"")) }
            guard exIdx < cols.count, !cols[exIdx].isEmpty else { continue }
            let d = (dateIdx.flatMap { $0 < cols.count ? iso.date(from: cols[$0]) : nil }) ?? Date()
            let title = (titleIdx.flatMap { $0 < cols.count ? cols[$0] : nil }) ?? "Imported Workout"
            let key = "\(Calendar.current.startOfDay(for: d))|\(title)"
            let exName = cols[exIdx]
            let reps = Int(repsIdx.flatMap { $0 < cols.count ? cols[$0] : nil } ?? "0") ?? 0
            let weight = Double(weightIdx.flatMap { $0 < cols.count ? cols[$0] : nil } ?? "0") ?? 0

            var w = byKey[key] ?? Workout(title: title.isEmpty ? "Imported Workout" : title, date: d, finishedAt: d.addingTimeInterval(3600))
            let newSet = WorkoutSet(weightKg: weight, reps: reps, completed: true)
            if let eIdx = w.entries.firstIndex(where: { $0.exerciseName == exName }) {
                w.entries[eIdx].sets.append(newSet)
            } else {
                w.entries.append(WorkoutEntry(exerciseSlug: exName.lowercased().replacingOccurrences(of: " ", with: "_"), exerciseName: exName, sets: [newSet]))
            }
            byKey[key] = w
        }
        let imported = byKey.values.sorted { $0.date > $1.date }
        workouts.append(contentsOf: imported)
        workouts.sort { $0.date > $1.date }
        return imported.count
    }
}
