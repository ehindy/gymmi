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
        let value = displayValue(kg: kg)
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = value.truncatingRemainder(dividingBy: 1) == 0 ? 0 : 1
        let num = formatter.string(from: NSNumber(value: value)) ?? "\(Int(value))"
        return "\(num) \(label)"
    }

    /// Value shown in the UI for a stored kg amount.
    func displayValue(kg: Double) -> Double { self == .kg ? kg : kg * 2.20462 }
    /// Stored kg for a value entered in this unit.
    func kg(fromDisplay value: Double) -> Double { self == .kg ? value : value / 2.20462 }
    /// Sensible stepper increment in display units.
    var step: Double { self == .kg ? 2.5 : 5 }
}

/// Distance unit preference, kept separate from weight units
/// (separate Weight Units / Distance Units settings).
enum DistanceUnit: String, Codable, CaseIterable {
    case km
    case mi

    var label: String { self == .km ? "Km" : "Mi" }

    func format(meters: Double) -> String {
        if meters < 1000 && self == .km { return "\(Int(meters.rounded())) m" }
        let value = self == .km ? meters / 1000 : meters / 1609.344
        return String(format: "%.2f %@", value, label.lowercased())
    }

    func displayValue(meters: Double) -> Double {
        self == .km ? meters : meters * 3.28084 // metres or feet for set entry
    }
    var entryLabel: String { self == .km ? "m" : "ft" }
    func meters(fromEntry value: Double) -> Double {
        self == .km ? value : value / 3.28084
    }
}

enum AppTheme: String, Codable, CaseIterable {
    case system
    case light
    case dark
}

/// Set phase/type. Warm-up (WU) and cool-down (CD) sets are excluded
/// from volume/progressive-overload stats, matching the reference copy;
/// drop sets count as working sets.
enum SetKind: String, Codable, CaseIterable {
    case normal
    case warmup
    case cooldown
    case drop

    var badge: String? {
        switch self {
        case .normal: return nil
        case .warmup: return "WU"
        case .cooldown: return "CD"
        case .drop: return "DS"
        }
    }
    var hebrewName: String {
        switch self {
        case .normal: return "רגיל"
        case .warmup: return "חימום"
        case .cooldown: return "שחרור"
        case .drop: return "דרופ סט"
        }
    }
    var englishName: String {
        switch self {
        case .normal: return "Normal"
        case .warmup: return "Warm Up"
        case .cooldown: return "Cool Down"
        case .drop: return "Drop Set"
        }
    }
    var countsTowardVolume: Bool { self == .normal || self == .drop }
}

/// Perceived effort / RPE 1...10 labels (effort scale copy:
/// Easy / Moderate / Hard / Very hard / All Out).
enum EffortScale {
    static func label(_ value: Int, hebrew: Bool) -> String {
        switch value {
        case ...3: return hebrew ? "קל" : "Easy"
        case 4...5: return hebrew ? "בינוני" : "Moderate"
        case 6...7: return hebrew ? "קשה" : "Hard"
        case 8...9: return hebrew ? "קשה מאוד" : "Very hard"
        default: return hebrew ? "מקסימום" : "All Out"
        }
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
    /// Set type; nil in old logs = derive from isWarmup.
    var setKind: SetKind?
    /// Per-set RPE/effort 1...10 when recorded.
    var rpe: Int?

    var kind: SetKind {
        get { setKind ?? (isWarmup ? .warmup : .normal) }
        set {
            setKind = newValue
            isWarmup = newValue == .warmup
        }
    }

    var volumeKg: Double {
        (completed && kind.countsTowardVolume) ? weightKg * Double(reps) : 0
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
        distanceMeters: Double? = nil,
        setKind: SetKind? = nil,
        rpe: Int? = nil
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
        self.setKind = setKind
        self.rpe = rpe
    }

    enum CodingKeys: String, CodingKey {
        case id, weightKg, reps, completed, isWarmup, isPersonalRecord, restSeconds, durationSeconds, distanceMeters, setKind, rpe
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
        setKind = try c.decodeIfPresent(SetKind.self, forKey: .setKind)
        rpe = try c.decodeIfPresent(Int.self, forKey: .rpe)
    }
}

struct WorkoutEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    var exerciseSlug: String
    var exerciseName: String
    var sets: [WorkoutSet] = [WorkoutSet()]
    /// Entries sharing a supersetId form a superset (nil = standalone).
    /// Optional so old workout logs decode unchanged.
    var supersetId: UUID?
    /// Per-exercise note.
    var note: String?
    /// Per-exercise rest override in seconds.
    var restSeconds: Int?
    /// tvl double-weight multiplier captured from the exercise library
    /// (2 = weight logged per hand, doubled for volume). nil = 1.
    var volumeMultiplier: Double?
    /// Optional per-exercise display/entry weight unit ("kg" or "lb").
    /// nil = follow WorkoutStore.weightUnit. Values are always stored in kg.
    var weightUnitRaw: String?

    func effectiveWeightUnit(default fallback: WeightUnit) -> WeightUnit {
        weightUnitRaw.flatMap(WeightUnit.init(rawValue:)) ?? fallback
    }

    var entryVolumeKg: Double {
        sets.reduce(0) { $0 + $1.volumeKg } * (volumeMultiplier ?? 1)
    }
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
    /// (e.g. an imported export). nil = not imported; zones are then computed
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
        entries.flatMap(\.sets).filter { $0.completed && $0.kind.countsTowardVolume }.reduce(0) { $0 + $1.reps }
    }
    /// Total Volume Lifted, honouring the tvl double-weight multiplier
    /// captured on each entry.
    var totalVolumeKg: Double {
        entries.reduce(0) { $0 + $1.entryVolumeKg }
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
    /// Optional targets (nil in old templates).
    var targetWeightKg: Double?
    var targetSeconds: Int?
    var targetDistanceMeters: Double?
    /// Items sharing a group number form a superset in the template.
    var supersetGroup: Int?
}

struct WorkoutTemplate: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var subtitle: String
    var estimatedMinutes: Int
    var items: [WorkoutTemplateItem]
    var isFavorite: Bool?
    var createdAt: Date?

    static let defaults: [WorkoutTemplate] = [
        WorkoutTemplate(
            name: "Push Day",
            subtitle: "Chest • Shoulders • Triceps",
            estimatedMinutes: 50,
            items: [
                WorkoutTemplateItem(exerciseSlug: "barbellBenchPress", exerciseName: "Bench Press", targetSets: 4, targetReps: 8),
                WorkoutTemplateItem(exerciseSlug: "dumbbellOverheadPress", exerciseName: "Dumbbell Shoulder Press", targetSets: 3, targetReps: 10),
                WorkoutTemplateItem(exerciseSlug: "pushUp", exerciseName: "Push-Up", targetSets: 3, targetReps: 15)
            ]
        ),
        WorkoutTemplate(
            name: "Pull Day",
            subtitle: "Back • Biceps • Rear Delts",
            estimatedMinutes: 45,
            items: [
                WorkoutTemplateItem(exerciseSlug: "pullUp", exerciseName: "Pull-Up", targetSets: 3, targetReps: 8),
                WorkoutTemplateItem(exerciseSlug: "barbellBentoverRow", exerciseName: "Barbell Bent Over Row", targetSets: 4, targetReps: 8),
                WorkoutTemplateItem(exerciseSlug: "latPulldown", exerciseName: "Lat Pulldown", targetSets: 3, targetReps: 12),
                WorkoutTemplateItem(exerciseSlug: "dumbbellBicepCurl", exerciseName: "Dumbbell Bicep Curl", targetSets: 3, targetReps: 12)
            ]
        ),
        WorkoutTemplate(
            name: "Leg Day",
            subtitle: "Quads • Hamstrings • Glutes",
            estimatedMinutes: 55,
            items: [
                WorkoutTemplateItem(exerciseSlug: "barbellBackSquat", exerciseName: "Barbell Back Squat", targetSets: 4, targetReps: 6),
                WorkoutTemplateItem(exerciseSlug: "barbellRomanianDeadlift", exerciseName: "Barbell Romanian Deadlift", targetSets: 3, targetReps: 8),
                WorkoutTemplateItem(exerciseSlug: "legPress", exerciseName: "Leg Press", targetSets: 3, targetReps: 12)
            ]
        ),
        // Extra local starter templates (the 500+ pre-made
        // templates were server-side and are not recoverable; these are
        // Gymmi's own, built from verified library slugs).
        WorkoutTemplate(
            name: "Full Body",
            subtitle: "Squat • Press • Row",
            estimatedMinutes: 60,
            items: [
                WorkoutTemplateItem(exerciseSlug: "gobletSquat", exerciseName: "Dumbbell Goblet Squat", targetSets: 3, targetReps: 10),
                WorkoutTemplateItem(exerciseSlug: "dumbbellBenchPress", exerciseName: "Dumbbell Bench Press", targetSets: 3, targetReps: 10),
                WorkoutTemplateItem(exerciseSlug: "benchSupportedDumbbellRow", exerciseName: "Dumbbell Single-Arm Row", targetSets: 3, targetReps: 10),
                WorkoutTemplateItem(exerciseSlug: "plank", exerciseName: "Plank", targetSets: 3, targetReps: 0, targetSeconds: 45)
            ]
        ),
        WorkoutTemplate(
            name: "Upper Body",
            subtitle: "Chest • Back • Arms",
            estimatedMinutes: 55,
            items: [
                WorkoutTemplateItem(exerciseSlug: "dumbbellInclineBenchPress", exerciseName: "Dumbbell Incline Bench Press", targetSets: 4, targetReps: 10),
                WorkoutTemplateItem(exerciseSlug: "cableSeatedRowWideHammerGrip", exerciseName: "Cable Hammer-Grip Wide Seated Row", targetSets: 4, targetReps: 10),
                WorkoutTemplateItem(exerciseSlug: "dumbbellOverheadPress", exerciseName: "Dumbbell Shoulder Press", targetSets: 3, targetReps: 10),
                WorkoutTemplateItem(exerciseSlug: "dumbbellBicepCurl", exerciseName: "Dumbbell Bicep Curl", targetSets: 3, targetReps: 12)
            ]
        ),
        WorkoutTemplate(
            name: "Deadlift Day",
            subtitle: "Posterior Chain",
            estimatedMinutes: 50,
            items: [
                WorkoutTemplateItem(exerciseSlug: "barbellDeadlift", exerciseName: "Barbell Deadlift", targetSets: 4, targetReps: 5),
                WorkoutTemplateItem(exerciseSlug: "barbellRomanianDeadlift", exerciseName: "Barbell Romanian Deadlift", targetSets: 3, targetReps: 8),
                WorkoutTemplateItem(exerciseSlug: "pullUp", exerciseName: "Pull-Up", targetSets: 3, targetReps: 8)
            ]
        )
    ]
}
