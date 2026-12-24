import Foundation
import Combine

/// Local-first JSON persistence store shared across iPhone and Apple Watch.
/// Zero third-party dependencies, instant offline access, easy iCloud Drive backup later.
@MainActor
public final class WorkoutStore: ObservableObject {
    @Published public var workouts: [WorkoutSession] = []
    @Published public var templates: [WorkoutTemplate] = []
    @Published public var customExercises: [ExerciseDefinition] = []
    @Published public var activeWorkout: WorkoutSession?
    @Published public var weightUnit: WeightUnit = .kg
    @Published public var distanceUnit: String = "Km"
    @Published public var startWeekOnSunday: Bool = true
    @Published public var profileDisplayName: String = "Gymmi Athlete"
    @Published public var profileHandle: String = "@gymmi"
    @Published public var preferHebrew: Bool = true
    @Published public var defaultRestSeconds: Int = 90
    @Published public var weeklyMinutesGoal: Int = 100

    private let fileURL: URL

    private struct Snapshot: Codable {
        var workouts: [WorkoutSession]
        var templates: [WorkoutTemplate]
        var customExercises: [ExerciseDefinition]
        var weightUnit: WeightUnit
        var distanceUnit: String?
        var startWeekOnSunday: Bool?
        var profileDisplayName: String?
        var profileHandle: String?
        var preferHebrew: Bool
        var defaultRestSeconds: Int
        var weeklyMinutesGoal: Int?
    }

    public var allExercises: [ExerciseDefinition] {
        ExerciseCatalog.defaultExercises + customExercises
    }

    public var recoveryStatuses: [MuscleRecoveryStatus] {
        MuscleRecoveryEngine.compute(workouts: workouts, exercises: allExercises)
    }

    public var currentWeekInterval: DateInterval {
        var cal = Calendar.current
        cal.firstWeekday = startWeekOnSunday ? 1 : 2
        return cal.dateInterval(of: .weekOfYear, for: .now) ?? DateInterval(start: .now, duration: 7 * 86400)
    }

    public var currentWeekDays: [Date] {
        let cal = Calendar.current
        let start = currentWeekInterval.start
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
    }

    public var weeklyActiveMinutes: Int {
        let interval = currentWeekInterval
        let totalSeconds = workouts
            .filter { $0.startedAt >= interval.start && $0.startedAt < interval.end }
            .reduce(0.0) { $0 + $1.duration }
        return Int((totalSeconds / 60.0).rounded())
    }

    public var currentWeekStreak: Int {
        guard !workouts.isEmpty else { return 0 }
        var cal = Calendar.current
        cal.firstWeekday = startWeekOnSunday ? 1 : 2
        var streak = 0
        var weekStart = currentWeekInterval.start

        for _ in 0..<104 {
            guard let weekEnd = cal.date(byAdding: .day, value: 7, to: weekStart) else { break }
            let hasWorkout = workouts.contains { $0.startedAt >= weekStart && $0.startedAt < weekEnd }
            if hasWorkout {
                streak += 1
            } else if streak > 0 {
                break
            } else {
                if let prev = cal.date(byAdding: .day, value: -7, to: weekStart) {
                    weekStart = prev
                    let prevHas = workouts.contains { $0.startedAt >= prev && $0.startedAt < weekStart.addingTimeInterval(7 * 86400) }
                    if !prevHas { break }
                    continue
                }
                break
            }
            guard let prevWeek = cal.date(byAdding: .day, value: -7, to: weekStart) else { break }
            weekStart = prevWeek
        }
        return streak
    }

    public func workouts(on day: Date) -> [WorkoutSession] {
        let cal = Calendar.current
        return workouts.filter { cal.isDate($0.startedAt, inSameDayAs: day) }
    }

    public func exportWorkoutsCSV() -> String {
        var csv = "date,workout,exercise,set,reps,weight,unit,warmup\n"
        let formatter = ISO8601DateFormatter()
        for workout in workouts {
            let dateStr = formatter.string(from: workout.startedAt)
            let safeTitle = workout.title.replacingOccurrences(of: "\"", with: "\"\"")
            for set in workout.sets {
                let safeEx = set.exerciseName.replacingOccurrences(of: "\"", with: "\"\"")
                csv += "\(dateStr),\"\(safeTitle)\",\"\(safeEx)\",\(set.setIndex),\(set.reps),\(set.weightKg),kg,\(set.isWarmup)\n"
            }
        }
        return csv
    }

    public init(filename: String = "gymmi_store.json") {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        self.fileURL = docs.appendingPathComponent(filename)
        load()
    }

    public func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path),
              let data = try? Data(contentsOf: fileURL),
              let snapshot = try? JSONDecoder.gymmi.decode(Snapshot.self, from: data) else {
            self.templates = ExerciseCatalog.defaultTemplates
            self.workouts = []
            self.customExercises = []
            return
        }
        self.workouts = snapshot.workouts.sorted { $0.startedAt > $1.startedAt }
        self.templates = snapshot.templates.isEmpty ? ExerciseCatalog.defaultTemplates : snapshot.templates
        self.customExercises = snapshot.customExercises
        self.weightUnit = snapshot.weightUnit
        self.distanceUnit = snapshot.distanceUnit ?? "Km"
        self.startWeekOnSunday = snapshot.startWeekOnSunday ?? true
        self.profileDisplayName = snapshot.profileDisplayName ?? "Gymmi Athlete"
        self.profileHandle = snapshot.profileHandle ?? "@gymmi"
        self.preferHebrew = snapshot.preferHebrew
        self.defaultRestSeconds = snapshot.defaultRestSeconds
        self.weeklyMinutesGoal = snapshot.weeklyMinutesGoal ?? 100
    }

    public func save() {
        let snapshot = Snapshot(
            workouts: workouts,
            templates: templates,
            customExercises: customExercises,
            weightUnit: weightUnit,
            distanceUnit: distanceUnit,
            startWeekOnSunday: startWeekOnSunday,
            profileDisplayName: profileDisplayName,
            profileHandle: profileHandle,
            preferHebrew: preferHebrew,
            defaultRestSeconds: defaultRestSeconds,
            weeklyMinutesGoal: weeklyMinutesGoal
        )
        if let data = try? JSONEncoder.gymmi.encode(snapshot) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

    public func startWorkout(title: String = "Strength Workout", kind: WorkoutKind = .strength) {
        guard activeWorkout == nil else { return }
        activeWorkout = WorkoutSession(title: title, kind: kind, startedAt: .now)
    }

    public func startWorkout(from template: WorkoutTemplate) {
        activeWorkout = WorkoutSession(
            title: template.name,
            kind: .strength,
            startedAt: .now,
            sourceTemplateId: template.id,
            sourceTemplateName: template.name
        )
    }

    public func addSet(
        exercise: ExerciseDefinition,
        reps: Int,
        weightKg: Double,
        isWarmup: Bool = false,
        isAutoDetected: Bool = false,
        restSeconds: TimeInterval? = nil
    ) {
        if activeWorkout == nil {
            startWorkout()
        }
        let existingCount = activeWorkout?.sets.filter { $0.exerciseId == exercise.id }.count ?? 0
        let prevBest = bestVolume(for: exercise.id)
        let candidateVol = isWarmup ? 0 : Double(reps) * weightKg
        let isPR = !isWarmup && candidateVol > prevBest && prevBest > 0

        let newSet = WorkoutSet(
            exerciseId: exercise.id,
            exerciseName: preferHebrew ? exercise.hebrewName : exercise.name,
            setIndex: existingCount + 1,
            reps: reps,
            weightKg: weightKg,
            isWarmup: isWarmup,
            isAutoDetected: isAutoDetected,
            isPersonalRecord: isPR,
            completedAt: .now,
            restSeconds: restSeconds
        )
        activeWorkout?.sets.append(newSet)
    }

    public func removeSet(id: UUID) {
        activeWorkout?.sets.removeAll { $0.id == id }
    }

    public func updateNotes(for workoutId: UUID, notes: String) {
        if let idx = workouts.firstIndex(where: { $0.id == workoutId }) {
            workouts[idx].notes = notes
            save()
        }
    }

    public func finishActiveWorkout(averageHeartRate: Double? = nil, activeCalories: Double? = nil) {
        guard var session = activeWorkout else { return }
        session.endedAt = .now
        if let hr = averageHeartRate { session.averageHeartRate = hr }
        if let cal = activeCalories { session.activeCalories = cal }
        if !session.sets.isEmpty {
            workouts.insert(session, at: 0)
            save()
        }
        activeWorkout = nil
    }

    public func discardActiveWorkout() {
        activeWorkout = nil
    }

    public func mergeSyncedWorkout(_ session: WorkoutSession) {
        if let idx = workouts.firstIndex(where: { $0.id == session.id }) {
            workouts[idx] = session
        } else {
            workouts.insert(session, at: 0)
            workouts.sort { $0.startedAt > $1.startedAt }
        }
        save()
    }

    public func addCustomExercise(_ exercise: ExerciseDefinition) {
        customExercises.append(exercise)
        save()
    }

    public func addTemplate(_ template: WorkoutTemplate) {
        templates.append(template)
        save()
    }

    public func deleteTemplate(id: UUID) {
        templates.removeAll { $0.id == id }
        save()
    }

    public func importMotraCSV(_ csvString: String) -> MotraCSVImporter.ImportResult {
        let result = MotraCSVImporter.parse(csvString: csvString)
        for session in result.workouts {
            if !workouts.contains(where: {
                Calendar.current.isDate($0.startedAt, equalTo: session.startedAt, toGranularity: .minute) &&
                $0.title == session.title
            }) {
                workouts.append(session)
            }
        }
        workouts.sort { $0.startedAt > $1.startedAt }
        save()
        return result
    }

    public func lastWeight(for exerciseId: String) -> Double {
        for workout in workouts {
            if let last = workout.sets.reversed().first(where: { $0.exerciseId == exerciseId && $0.weightKg > 0 }) {
                return last.weightKg
            }
        }
        return 20
    }

    public func bestVolume(for exerciseId: String) -> Double {
        var best: Double = 0
        for workout in workouts {
            for set in workout.sets where set.exerciseId == exerciseId && !set.isWarmup {
                best = max(best, set.volumeKg)
            }
        }
        return best
    }

    public func volumeHistory(for workoutTitle: String) -> [Double] {
        workouts
            .filter { $0.title == workoutTitle }
            .sorted { $0.startedAt < $1.startedAt }
            .suffix(6)
            .map { $0.totalVolumeKg }
    }

    public func exerciseName(_ exercise: ExerciseDefinition) -> String {
        preferHebrew ? exercise.hebrewName : exercise.name
    }
}

public extension JSONEncoder {
    static var gymmi: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}

public extension JSONDecoder {
    static var gymmi: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
