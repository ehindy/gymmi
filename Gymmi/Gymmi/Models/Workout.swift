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
        restSeconds: TimeInterval? = nil
    ) {
        self.id = id
        self.weightKg = weightKg
        self.reps = reps
        self.completed = completed
        self.isWarmup = isWarmup
        self.isPersonalRecord = isPersonalRecord
        self.restSeconds = restSeconds
    }

    enum CodingKeys: String, CodingKey {
        case id, weightKg, reps, completed, isWarmup, isPersonalRecord, restSeconds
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
    }
}

struct WorkoutEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    var exerciseSlug: String
    var exerciseName: String
    var sets: [WorkoutSet] = [WorkoutSet()]
}

struct Workout: Codable, Identifiable, Hashable {
    var id = UUID()
    var title: String = "Workout"
    var kind: WorkoutKind = .strength
    var date: Date = Date()
    var entries: [WorkoutEntry] = []
    var finishedAt: Date?
    var averageHeartRate: Double?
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
        self.activeCalories = activeCalories
        self.sourceTemplateName = sourceTemplateName
        self.notes = notes
    }

    enum CodingKeys: String, CodingKey {
        case id, title, kind, date, entries, finishedAt, averageHeartRate, activeCalories, sourceTemplateName, notes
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
        activeCalories = try c.decodeIfPresent(Double.self, forKey: .activeCalories)
        sourceTemplateName = try c.decodeIfPresent(String.self, forKey: .sourceTemplateName)
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
    }

    var duration: TimeInterval {
        max(0, (finishedAt ?? Date()).timeIntervalSince(date))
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
