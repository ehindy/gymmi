import Foundation

/// Local rule-based workout generator.
///
/// Inputs mirror a server/AI-driven generator (intensity, familiarity,
/// superset density, duration, warm-up/cool-down, excluded exercises).
/// Gymmi has no backend, so this reproduces the same inputs locally:
/// pick recovered (or chosen) muscle groups, then popularity-weighted
/// exercises matching the available equipment, with sets/reps/rest by
/// intensity and weights prefilled from history or the library default.
struct WorkoutGeneratorOptions {
    var minutes: Int = 45
    var intensity: Intensity = .medium
    /// Empty = auto (most recovered muscle groups).
    var muscleGroups: [GymmiMuscleGroup] = []
    /// Empty = all equipment. ["bodyweight"] = no equipment.
    var equipment: [String] = []
    var includeSupersets: Bool = false
    var includeWarmupSet: Bool = true

    enum Intensity: String, CaseIterable, Identifiable {
        case low, medium, high
        var id: String { rawValue }
        var hebrewName: String {
            switch self {
            case .low: return "קל"
            case .medium: return "בינוני"
            case .high: return "גבוה"
            }
        }
        var sets: Int {
            switch self {
            case .low: return 3
            case .medium: return 4
            case .high: return 5
            }
        }
        var reps: Int {
            switch self {
            case .low: return 14
            case .medium: return 10
            case .high: return 6
            }
        }
        var restSeconds: Int {
            switch self {
            case .low: return 60
            case .medium: return 90
            case .high: return 120
            }
        }
        var timeSetSeconds: Int {
            switch self {
            case .low: return 30
            case .medium: return 45
            case .high: return 60
            }
        }
    }
}

@MainActor
enum WorkoutGenerator {
    static func generate(
        options: WorkoutGeneratorOptions,
        exerciseStore: ExerciseStore,
        workoutStore: WorkoutStore
    ) -> Workout {
        let exerciseCount = min(8, max(3, options.minutes / 10 + 1))

        // Muscle targets: chosen, or the most recovered groups.
        var targets = options.muscleGroups
        if targets.isEmpty {
            targets = workoutStore.recoveryStatuses(using: exerciseStore)
                .sorted { $0.recoveryFraction > $1.recoveryFraction }
                .prefix(max(2, exerciseCount / 2 + 1))
                .map(\.muscle)
        }

        let familiarCounts = workoutStore.exerciseUseCounts()
        var chosen: [Exercise] = []
        var chosenSlugs: Set<String> = []

        // Round-robin across target muscles so coverage is balanced.
        var round = 0
        while chosen.count < exerciseCount && round < 4 {
            for muscle in targets where chosen.count < exerciseCount {
                let pool = exerciseStore.exercises.filter { ex in
                    !chosenSlugs.contains(ex.slug)
                        && !workoutStore.excludedSlugs.contains(ex.slug)
                        && ex.primaryMuscles.contains { GymmiMuscleGroup.map(raw: $0) == muscle }
                        && equipmentMatches(ex, allowed: options.equipment)
                }
                if let pick = weightedPick(pool, workoutStore: workoutStore, familiarCounts: familiarCounts) {
                    chosen.append(pick)
                    chosenSlugs.insert(pick.slug)
                }
            }
            round += 1
        }

        // Fallback: any popular exercise matching equipment.
        if chosen.isEmpty {
            let pool = exerciseStore.exercises.filter {
                !workoutStore.excludedSlugs.contains($0.slug)
                    && equipmentMatches($0, allowed: options.equipment)
            }
            chosen = Array(pool.sorted { $0.popularityValue > $1.popularityValue }.prefix(exerciseCount))
        }

        var entries: [WorkoutEntry] = []
        for (index, exercise) in chosen.enumerated() {
            var sets: [WorkoutSet] = []
            if options.includeWarmupSet && index == 0 && exercise.isRepsPrimary {
                var warmup = workoutStore.prefillSet(for: exercise)
                if warmup.weightKg > 0 {
                    warmup.weightKg = (warmup.weightKg * 0.5 / 2.5).rounded() * 2.5
                }
                warmup.reps = 12
                warmup.kind = .warmup
                sets.append(warmup)
            }
            for _ in 0..<options.intensity.sets {
                var set = workoutStore.prefillSet(for: exercise)
                switch exercise.primaryMetricValue {
                case "time":
                    set.durationSeconds = TimeInterval(options.intensity.timeSetSeconds)
                    set.reps = 0
                case "distance":
                    set.distanceMeters = 40
                    set.reps = 0
                default:
                    set.reps = options.intensity.reps
                }
                set.restSeconds = TimeInterval(options.intensity.restSeconds)
                sets.append(set)
            }
            var entry = WorkoutEntry(
                exerciseSlug: exercise.slug,
                exerciseName: exercise.name,
                sets: sets)
            entry.restSeconds = options.intensity.restSeconds
            entry.volumeMultiplier = exercise.doubleWeightMultiplier
            entries.append(entry)
        }

        // Optional supersets: pair adjacent exercises.
        if options.includeSupersets && entries.count >= 4 {
            for pairStart in stride(from: 0, to: entries.count - 1, by: 2) {
                let groupId = UUID()
                entries[pairStart].supersetId = groupId
                entries[pairStart + 1].supersetId = groupId
            }
        }

        let titleMuscles = targets.prefix(2)
            .map { workoutStore.preferHebrew ? $0.hebrewName : $0.displayName }
            .joined(separator: " + ")
        return Workout(
            title: titleMuscles.isEmpty
                ? (workoutStore.preferHebrew ? "אימון מותאם" : "Generated Workout")
                : titleMuscles,
            kind: .strength,
            date: Date(),
            entries: entries,
            sourceTemplateName: workoutStore.preferHebrew ? "צור אימון" : "Generate")
    }

    private static func equipmentMatches(_ exercise: Exercise, allowed: [String]) -> Bool {
        guard !allowed.isEmpty else { return true }
        return !Set(exercise.equipmentOrBodyweight).isDisjoint(with: allowed)
    }

    /// Popularity-weighted pick, boosted for favorites and familiar
    /// exercises (familiarity input, local approximation).
    private static func weightedPick(
        _ pool: [Exercise],
        workoutStore: WorkoutStore,
        familiarCounts: [String: Int]
    ) -> Exercise? {
        guard !pool.isEmpty else { return nil }
        let weights = pool.map { ex -> Double in
            var w = Double(max(10, ex.popularityValue))
            if workoutStore.favoriteSlugs.contains(ex.slug) { w += 40 }
            w += Double(min(30, (familiarCounts[ex.slug] ?? 0) * 5))
            return w
        }
        let total = weights.reduce(0, +)
        var roll = Double.random(in: 0..<total)
        for (index, weight) in weights.enumerated() {
            roll -= weight
            if roll <= 0 { return pool[index] }
        }
        return pool.last
    }
}
