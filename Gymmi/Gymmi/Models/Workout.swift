import Foundation

enum WorkoutKind: String, Codable, CaseIterable {
    case strength
    case cardio
}

enum WeightUnit: String, Codable, CaseIterable {
    case kg
    case lb

    var label: String { rawValue }

    func format(_ kg: Double) -> String {
        let value = self == .kg ? kg : kg * 2.20462
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = value.truncatingRemainder(dividingBy: 1) == 0 ? 0 : 1
        let num = formatter.string(from: NSNumber(value: value)) ?? "\(Int(value))"
        return "\(num) \(label)"
    }
}

enum GymmiMuscleGroup: String, Codable, CaseIterable, Identifiable {
    case chest
    case back
    case shoulders
    case biceps
    case triceps
    case quads
    case hamstrings
    case glutes
    case calves
    case core
    case tibialis

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .chest: return "Chest"
        case .back: return "Back"
        case .shoulders: return "Shoulders"
        case .biceps: return "Biceps"
        case .triceps: return "Triceps"
        case .quads: return "Quads"
        case .hamstrings: return "Hamstrings"
        case .glutes: return "Glutes"
        case .calves: return "Calves"
        case .core: return "Abs"
        case .tibialis: return "Tibialis"
        }
    }

    var hebrewName: String {
        switch self {
        case .chest: return "חזה"
        case .back: return "גב"
        case .shoulders: return "כתפיים"
        case .biceps: return "יד קדמית"
        case .triceps: return "יד אחורית"
        case .quads: return "ארבע ראשי"
        case .hamstrings: return "ירך אחורית"
        case .glutes: return "ישבן"
        case .calves: return "שוקיים"
        case .core: return "בטן וליבה"
        case .tibialis: return "טיביאליס"
        }
    }

    var recoveryHours: Double {
        switch self {
        case .quads, .hamstrings, .glutes, .back: return 72
        case .chest, .shoulders: return 60
        case .biceps, .triceps, .calves, .core, .tibialis: return 48
        }
    }

    static func map(raw: String) -> GymmiMuscleGroup? {
        let key = raw.lowercased()
        if key.contains("chest") || key.contains("pec") { return .chest }
        if key.contains("lat") || key.contains("back") || key.contains("trap") || key.contains("rhomb") { return .back }
        if key.contains("shoulder") || key.contains("delt") { return .shoulders }
        if key.contains("bicep") { return .biceps }
        if key.contains("tricep") { return .triceps }
        if key.contains("quad") { return .quads }
        if key.contains("ham") { return .hamstrings }
        if key.contains("glute") || key.contains("abduct") || key.contains("adduct") { return .glutes }
        if key.contains("calf") || key.contains("calves") { return .calves }
        if key.contains("ab") || key.contains("core") || key.contains("oblique") { return .core }
        if key.contains("tibial") { return .tibialis }
        return nil
    }
}

struct MuscleRecoveryStatus: Identifiable, Hashable {
    var id: GymmiMuscleGroup { muscle }
    let muscle: GymmiMuscleGroup
    let recoveryFraction: Double
    let lastTrainedAt: Date?
    let weeklySets: Int

    var percentage: Int { Int((recoveryFraction * 100).rounded()) }

    var daysToRecover: Int {
        if recoveryFraction >= 0.99 { return 0 }
        return max(1, Int(ceil((1.0 - recoveryFraction) * (muscle.recoveryHours / 24.0))))
    }
}

struct WorkoutSet: Codable, Identifiable, Hashable {
    var id = UUID()
    var weightKg: Double = 0
    var reps: Int = 0
    var completed: Bool = false
    var isWarmup: Bool = false
    var isPersonalRecord: Bool = false
    var restSeconds: TimeInterval?
    /// Set duration / distance when known (cardio sets, imported workouts).
    var durationSeconds: TimeInterval?
    var distanceMeters: Double?

    var volumeKg: Double {
        (completed && !isWarmup) ? weightKg * Double(reps) : 0
    }

    init(
        id: UUID = UUID(),
        weightKg: Double = 0,
        reps: Int = 0,
        completed: Bool = false,
        isWarmup: Bool = false,
        isPersonalRecord: Bool = false,
        restSeconds: TimeInterval? = nil,
        durationSeconds: TimeInterval? = nil,
        distanceMeters: Double? = nil
    ) {
        self.id = id
        self.weightKg = weightKg
        self.reps = reps
        self.completed = completed
        self.isWarmup = isWarmup
        self.isPersonalRecord = isPersonalRecord
        self.restSeconds = restSeconds
        self.durationSeconds = durationSeconds
        self.distanceMeters = distanceMeters
    }

    enum CodingKeys: String, CodingKey {
        case id, weightKg, reps, completed, isWarmup, isPersonalRecord, restSeconds, durationSeconds, distanceMeters
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        weightKg = try c.decodeIfPresent(Double.self, forKey: .weightKg) ?? 0
        reps = try c.decodeIfPresent(Int.self, forKey: .reps) ?? 0
        completed = try c.decodeIfPresent(Bool.self, forKey: .completed) ?? false
        isWarmup = try c.decodeIfPresent(Bool.self, forKey: .isWarmup) ?? false
        isPersonalRecord = try c.decodeIfPresent(Bool.self, forKey: .isPersonalRecord) ?? false
        restSeconds = try c.decodeIfPresent(TimeInterval.self, forKey: .restSeconds)
        durationSeconds = try c.decodeIfPresent(TimeInterval.self, forKey: .durationSeconds)
        distanceMeters = try c.decodeIfPresent(Double.self, forKey: .distanceMeters)
    }
}

struct WorkoutEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    var exerciseSlug: String
    var exerciseName: String
    var sets: [WorkoutSet] = [WorkoutSet()]
}

/// One real heart-rate measurement (from the watch). Never synthesized.
struct HeartRateSample: Codable, Hashable {
    var timestamp: Date
    var bpm: Double
}

struct Workout: Codable, Identifiable, Hashable {
    var id = UUID()
    var title: String = "Workout"
    var kind: WorkoutKind = .strength
    var date: Date = Date()
    var entries: [WorkoutEntry] = []
    var finishedAt: Date?
    var averageHeartRate: Double?
    var maxHeartRate: Double?
    /// Real HR samples recorded during the workout (watch). Empty = no data.
    var heartRateSamples: [HeartRateSample] = []
    /// Seconds spent in HR zones 1...5 when known from an import
    /// (e.g. Motra export). nil = not imported; zones are then computed
    /// from heartRateSamples, or shown as unavailable.
    var heartRateZoneSeconds: [Double]?
    /// Perceived effort (1...10) when recorded/imported.
    var effort: Int?
    var activeCalories: Double?
    var sourceTemplateName: String?
    var notes: String = ""

    init(
        id: UUID = UUID(),
        title: String = "Workout",
        kind: WorkoutKind = .strength,
        date: Date = Date(),
        entries: [WorkoutEntry] = [],
        finishedAt: Date? = nil,
        averageHeartRate: Double? = nil,
        maxHeartRate: Double? = nil,
        heartRateSamples: [HeartRateSample] = [],
        heartRateZoneSeconds: [Double]? = nil,
        effort: Int? = nil,
        activeCalories: Double? = nil,
        sourceTemplateName: String? = nil,
        notes: String = ""
    ) {
        self.id = id
        self.title = title
        self.kind = kind
        self.date = date
        self.entries = entries
        self.finishedAt = finishedAt
        self.averageHeartRate = averageHeartRate
        self.maxHeartRate = maxHeartRate
        self.heartRateSamples = heartRateSamples
        self.heartRateZoneSeconds = heartRateZoneSeconds
        self.effort = effort
        self.activeCalories = activeCalories
        self.sourceTemplateName = sourceTemplateName
        self.notes = notes
    }

    enum CodingKeys: String, CodingKey {
        case id, title, kind, date, entries, finishedAt, averageHeartRate, maxHeartRate, heartRateSamples, heartRateZoneSeconds, effort, activeCalories, sourceTemplateName, notes
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? "Workout"
        kind = try c.decodeIfPresent(WorkoutKind.self, forKey: .kind) ?? .strength
        date = try c.decodeIfPresent(Date.self, forKey: .date) ?? Date()
        entries = try c.decodeIfPresent([WorkoutEntry].self, forKey: .entries) ?? []
        finishedAt = try c.decodeIfPresent(Date.self, forKey: .finishedAt)
        averageHeartRate = try c.decodeIfPresent(Double.self, forKey: .averageHeartRate)
        maxHeartRate = try c.decodeIfPresent(Double.self, forKey: .maxHeartRate)
        heartRateSamples = try c.decodeIfPresent([HeartRateSample].self, forKey: .heartRateSamples) ?? []
        heartRateZoneSeconds = try c.decodeIfPresent([Double].self, forKey: .heartRateZoneSeconds)
        effort = try c.decodeIfPresent(Int.self, forKey: .effort)
        activeCalories = try c.decodeIfPresent(Double.self, forKey: .activeCalories)
        sourceTemplateName = try c.decodeIfPresent(String.self, forKey: .sourceTemplateName)
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
    }

    var duration: TimeInterval {
        max(0, (finishedAt ?? Date()).timeIntervalSince(date))
    }

    // MARK: Real heart-rate data (no invented fallbacks)

    /// Zone boundaries in bpm: zone 1 <105, 2: 105-123, 3: 124-141,
    /// 4: 142-158, 5: 159+. Matches the ranges the app always displayed.
    static let heartRateZoneUpperBounds: [Double] = [105, 124, 142, 159]

    static func heartRateZoneIndex(bpm: Double) -> Int {
        for (i, bound) in heartRateZoneUpperBounds.enumerated() where bpm < bound { return i }
        return 4
    }

    var hasHeartRateData: Bool {
        !heartRateSamples.isEmpty
            || (heartRateZoneSeconds?.contains { $0 > 0 } ?? false)
            || (averageHeartRate ?? 0) > 0
    }

    /// Average from real samples when present, else the stored average
    /// (only if one was actually recorded/imported). nil = no data.
    var realAverageHeartRate: Double? {
        if !heartRateSamples.isEmpty {
            return heartRateSamples.reduce(0) { $0 + $1.bpm } / Double(heartRateSamples.count)
        }
        if let averageHeartRate, averageHeartRate > 0 { return averageHeartRate }
        return nil
    }

    var realMaxHeartRate: Double? {
        if let m = heartRateSamples.map(\.bpm).max() { return m }
        if let maxHeartRate, maxHeartRate > 0 { return maxHeartRate }
        return nil
    }

    /// Seconds in zones 1...5 from imported durations or real samples.
    /// nil when neither exists — the UI must show an empty state.
    var realHeartRateZoneSeconds: [Double]? {
        if let zones = heartRateZoneSeconds, zones.count == 5, zones.contains(where: { $0 > 0 }) {
            return zones
        }
        guard heartRateSamples.count >= 2 else { return nil }
        let sorted = heartRateSamples.sorted { $0.timestamp < $1.timestamp }
        var zones = [Double](repeating: 0, count: 5)
        for i in 0..<(sorted.count - 1) {
            // Cap gaps (paused/disconnected) so they don't inflate a zone.
            let dt = min(15, max(0, sorted[i + 1].timestamp.timeIntervalSince(sorted[i].timestamp)))
            zones[Self.heartRateZoneIndex(bpm: sorted[i].bpm)] += dt
        }
        return zones.contains { $0 > 0 } ? zones : nil
    }

    var totalSets: Int { entries.reduce(0) { $0 + $1.sets.count } }
    var completedSets: Int { entries.reduce(0) { $0 + $1.sets.filter(\.completed).count } }
    var totalReps: Int {
        entries.flatMap(\.sets).filter { $0.completed && !$0.isWarmup }.reduce(0) { $0 + $1.reps }
    }
    var totalVolumeKg: Double {
        entries.flatMap(\.sets).reduce(0) { $0 + $1.volumeKg }
    }
    var averageRestSeconds: TimeInterval {
        let rests = entries.flatMap(\.sets).compactMap(\.restSeconds).filter { $0 > 0 }
        guard !rests.isEmpty else { return 0 }
        return rests.reduce(0, +) / Double(rests.count)
    }

    @MainActor
    func primaryMuscles(using store: ExerciseStore) -> [GymmiMuscleGroup] {
        var seen: Set<GymmiMuscleGroup> = []
        var result: [GymmiMuscleGroup] = []
        for entry in entries {
            guard let ex = store.exercise(slug: entry.exerciseSlug) else { continue }
            for raw in ex.primaryMuscles {
                if let group = GymmiMuscleGroup.map(raw: raw), !seen.contains(group) {
                    seen.insert(group)
                    result.append(group)
                }
            }
        }
        return result
    }
}

struct WorkoutTemplateItem: Codable, Identifiable, Hashable {
    var id = UUID()
    var exerciseSlug: String
    var exerciseName: String
    var targetSets: Int = 3
    var targetReps: Int = 10
}

struct WorkoutTemplate: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var subtitle: String
    var estimatedMinutes: Int
    var items: [WorkoutTemplateItem]

    static let defaults: [WorkoutTemplate] = [
        WorkoutTemplate(
            name: "Push Day",
            subtitle: "Chest • Shoulders • Triceps",
            estimatedMinutes: 50,
            items: [
                WorkoutTemplateItem(exerciseSlug: "barbellBenchPress", exerciseName: "Bench Press", targetSets: 4, targetReps: 8),
                WorkoutTemplateItem(exerciseSlug: "overheadPress", exerciseName: "Overhead Press", targetSets: 3, targetReps: 10),
                WorkoutTemplateItem(exerciseSlug: "pushUp", exerciseName: "Push-Up", targetSets: 3, targetReps: 15)
            ]
        ),
        WorkoutTemplate(
            name: "Pull Day",
            subtitle: "Back • Biceps • Rear Delts",
            estimatedMinutes: 45,
            items: [
                WorkoutTemplateItem(exerciseSlug: "pullUp", exerciseName: "Pull-Up", targetSets: 3, targetReps: 8),
                WorkoutTemplateItem(exerciseSlug: "dumbbellBicepCurl", exerciseName: "Bicep Curl", targetSets: 3, targetReps: 12)
            ]
        ),
        WorkoutTemplate(
            name: "Leg Day",
            subtitle: "Quads • Hamstrings • Glutes",
            estimatedMinutes: 55,
            items: [
                WorkoutTemplateItem(exerciseSlug: "barbellBackSquat", exerciseName: "Back Squat", targetSets: 4, targetReps: 6),
                WorkoutTemplateItem(exerciseSlug: "deadlift", exerciseName: "Deadlift", targetSets: 3, targetReps: 5)
            ]
        )
    ]
}
