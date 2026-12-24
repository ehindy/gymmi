import Foundation

/// Workout category used to color-code days in My Week and the full Calendar (white = strength, lime = cardio/other).
public enum WorkoutKind: String, Codable, CaseIterable {
    case strength
    case cardio
}

/// Muscle groups used for categorization, workout generation, and recovery heatmaps.
public enum MuscleGroup: String, Codable, CaseIterable, Identifiable {
    case chest
    case back
    case shoulders
    case biceps
    case triceps
    case forearms
    case quads
    case hamstrings
    case glutes
    case calves
    case core
    case tibialis

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .chest: return "Chest"
        case .back: return "Back"
        case .shoulders: return "Shoulders"
        case .biceps: return "Biceps"
        case .triceps: return "Triceps"
        case .forearms: return "Forearms"
        case .quads: return "Quads"
        case .hamstrings: return "Hamstrings"
        case .glutes: return "Glutes"
        case .calves: return "Calves"
        case .core: return "Abs"
        case .tibialis: return "Tibialis"
        }
    }

    public var hebrewName: String {
        switch self {
        case .chest: return "חזה"
        case .back: return "גב"
        case .shoulders: return "כתפיים"
        case .biceps: return "יד קדמית"
        case .triceps: return "יד אחורית"
        case .forearms: return "אמות"
        case .quads: return "ארבע ראשי"
        case .hamstrings: return "ירך אחורית"
        case .glutes: return "ישבן"
        case .calves: return "שוקיים"
        case .core: return "בטן וליבה"
        case .tibialis: return "טיביאליס"
        }
    }

    /// Standard recovery window in hours for a moderately heavy session.
    public var recoveryHours: Double {
        switch self {
        case .quads, .hamstrings, .glutes, .back:
            return 72
        case .chest, .shoulders:
            return 60
        case .biceps, .triceps, .forearms, .calves, .core, .tibialis:
            return 48
        }
    }
}

public enum EquipmentType: String, Codable, CaseIterable, Identifiable {
    case dumbbell
    case barbell
    case cable
    case machine
    case kettlebell
    case bodyweight
    case band
    case other

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .dumbbell: return "Dumbbell"
        case .barbell: return "Barbell"
        case .cable: return "Cable"
        case .machine: return "Machine"
        case .kettlebell: return "Kettlebell"
        case .bodyweight: return "Bodyweight"
        case .band: return "Resistance Band"
        case .other: return "Other"
        }
    }

    public var symbolName: String {
        switch self {
        case .dumbbell: return "dumbbell.fill"
        case .barbell: return "figure.strengthtraining.traditional"
        case .cable: return "arrow.up.and.down.circle"
        case .machine: return "gearshape.fill"
        case .kettlebell: return "figure.strengthtraining.functional"
        case .bodyweight: return "figure.core.training"
        case .band: return "waveform.path"
        case .other: return "ellipsis.circle"
        }
    }
}

public enum ExerciseTrackingMode: String, Codable, CaseIterable {
    case autoDetected
    case manual
    case custom
}

public struct ExerciseDefinition: Codable, Identifiable, Hashable {
    public let id: String
    public var name: String
    public var hebrewName: String
    public var aliases: [String]
    public var primaryMuscle: MuscleGroup
    public var secondaryMuscles: [MuscleGroup]
    public var equipment: EquipmentType
    public var isUnilateral: Bool
    public var isRepBased: Bool
    public var isWeighted: Bool
    public var includeInTVL: Bool
    public var passiveMET: Double
    public var activeMET: Double
    public var calorieFactor: Double
    public var popularity: Int
    public var trackingMode: ExerciseTrackingMode
    /// Default sensitivity threshold for peak-detection rep counting (g-force / gyro units).
    public var motionThreshold: Double
    /// Minimum duration (seconds) between valid reps to filter jitter.
    public var minRepDuration: Double

    public init(
        id: String = UUID().uuidString,
        name: String,
        hebrewName: String = "",
        aliases: [String] = [],
        primaryMuscle: MuscleGroup,
        secondaryMuscles: [MuscleGroup] = [],
        equipment: EquipmentType,
        isUnilateral: Bool = false,
        isRepBased: Bool = true,
        isWeighted: Bool = true,
        includeInTVL: Bool = true,
        passiveMET: Double = 1.5,
        activeMET: Double = 5.0,
        calorieFactor: Double = 1.0,
        popularity: Int = 50,
        trackingMode: ExerciseTrackingMode = .autoDetected,
        motionThreshold: Double = 0.45,
        minRepDuration: Double = 0.7
    ) {
        self.id = id
        self.name = name
        self.hebrewName = hebrewName.isEmpty ? name : hebrewName
        self.aliases = aliases
        self.primaryMuscle = primaryMuscle
        self.secondaryMuscles = secondaryMuscles
        self.equipment = equipment
        self.isUnilateral = isUnilateral
        self.isRepBased = isRepBased
        self.isWeighted = isWeighted
        self.includeInTVL = includeInTVL
        self.passiveMET = passiveMET
        self.activeMET = activeMET
        self.calorieFactor = calorieFactor
        self.popularity = popularity
        self.trackingMode = trackingMode
        self.motionThreshold = motionThreshold
        self.minRepDuration = minRepDuration
    }
}

public struct HeartRateSample: Codable, Hashable, Identifiable {
    public var id: Date { timestamp }
    public var timestamp: Date
    public var bpm: Double

    public init(timestamp: Date, bpm: Double) {
        self.timestamp = timestamp
        self.bpm = bpm
    }
}

public struct WorkoutSet: Codable, Identifiable, Hashable {
    public let id: UUID
    public var exerciseId: String
    public var exerciseName: String
    public var setIndex: Int
    public var reps: Int
    public var weightKg: Double
    public var isWarmup: Bool
    public var isAutoDetected: Bool
    public var isPersonalRecord: Bool
    public var completedAt: Date
    public var restSeconds: TimeInterval?

    public init(
        id: UUID = UUID(),
        exerciseId: String,
        exerciseName: String,
        setIndex: Int,
        reps: Int,
        weightKg: Double,
        isWarmup: Bool = false,
        isAutoDetected: Bool = false,
        isPersonalRecord: Bool = false,
        completedAt: Date = .now,
        restSeconds: TimeInterval? = nil
    ) {
        self.id = id
        self.exerciseId = exerciseId
        self.exerciseName = exerciseName
        self.setIndex = setIndex
        self.reps = reps
        self.weightKg = weightKg
        self.isWarmup = isWarmup
        self.isAutoDetected = isAutoDetected
        self.isPersonalRecord = isPersonalRecord
        self.completedAt = completedAt
        self.restSeconds = restSeconds
    }

    /// Total Volume Lifted (TVL) for this set.
    public var volumeKg: Double {
        isWarmup ? 0 : Double(reps) * weightKg
    }

    /// Epley formula estimate for 1-Rep Max.
    public var estimated1RM: Double {
        guard reps > 0, weightKg > 0 else { return 0 }
        if reps == 1 { return weightKg }
        return weightKg * (1.0 + Double(reps) / 30.0)
    }
}

public struct WorkoutSession: Codable, Identifiable, Hashable {
    public let id: UUID
    public var title: String
    public var kind: WorkoutKind
    public var startedAt: Date
    public var endedAt: Date?
    public var sets: [WorkoutSet]
    public var averageHeartRate: Double?
    public var activeCalories: Double?
    public var heartRateSamples: [HeartRateSample]
    public var sourceTemplateId: UUID?
    public var sourceTemplateName: String?
    public var notes: String

    public init(
        id: UUID = UUID(),
        title: String,
        kind: WorkoutKind = .strength,
        startedAt: Date = .now,
        endedAt: Date? = nil,
        sets: [WorkoutSet] = [],
        averageHeartRate: Double? = nil,
        activeCalories: Double? = nil,
        heartRateSamples: [HeartRateSample] = [],
        sourceTemplateId: UUID? = nil,
        sourceTemplateName: String? = nil,
        notes: String = ""
    ) {
        self.id = id
        self.title = title
        self.kind = kind
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.sets = sets
        self.averageHeartRate = averageHeartRate
        self.activeCalories = activeCalories
        self.heartRateSamples = heartRateSamples
        self.sourceTemplateId = sourceTemplateId
        self.sourceTemplateName = sourceTemplateName
        self.notes = notes
    }

    public var duration: TimeInterval {
        (endedAt ?? .now).timeIntervalSince(startedAt)
    }

    /// Total Volume Lifted (TVL) across all working sets.
    public var totalVolumeKg: Double {
        sets.reduce(0) { $0 + $1.volumeKg }
    }

    public var workingSetCount: Int {
        sets.filter { !$0.isWarmup }.count
    }

    public var totalReps: Int {
        sets.filter { !$0.isWarmup }.reduce(0) { $0 + $1.reps }
    }

    public var averageRestSeconds: TimeInterval {
        let rests = sets.compactMap { $0.restSeconds }.filter { $0 > 0 }
        guard !rests.isEmpty else { return 0 }
        return rests.reduce(0, +) / Double(rests.count)
    }

    /// Groups sets by exercise preserving order of first appearance.
    public var groupedExercises: [(exerciseId: String, name: String, sets: [WorkoutSet])] {
        var order: [String] = []
        var map: [String: (name: String, sets: [WorkoutSet])] = [:]
        for set in sets {
            if map[set.exerciseId] == nil {
                order.append(set.exerciseId)
                map[set.exerciseId] = (name: set.exerciseName, sets: [set])
            } else {
                map[set.exerciseId]?.sets.append(set)
            }
        }
        return order.compactMap { id in
            guard let entry = map[id] else { return nil }
            return (exerciseId: id, name: entry.name, sets: entry.sets)
        }
    }

    public func primaryMuscles(using catalog: [ExerciseDefinition]) -> [MuscleGroup] {
        var seen: Set<MuscleGroup> = []
        var result: [MuscleGroup] = []
        for group in groupedExercises {
            if let def = catalog.first(where: { $0.id == group.exerciseId }), !seen.contains(def.primaryMuscle) {
                seen.insert(def.primaryMuscle)
                result.append(def.primaryMuscle)
            }
        }
        return result
    }
}

public struct TemplateExercise: Codable, Identifiable, Hashable {
    public let id: UUID
    public var exerciseId: String
    public var targetSets: Int
    public var targetReps: Int
    public var defaultWeightKg: Double
    public var restSeconds: Int

    public init(
        id: UUID = UUID(),
        exerciseId: String,
        targetSets: Int = 3,
        targetReps: Int = 10,
        defaultWeightKg: Double = 20,
        restSeconds: Int = 90
    ) {
        self.id = id
        self.exerciseId = exerciseId
        self.targetSets = targetSets
        self.targetReps = targetReps
        self.defaultWeightKg = defaultWeightKg
        self.restSeconds = restSeconds
    }
}

public struct WorkoutTemplate: Codable, Identifiable, Hashable {
    public let id: UUID
    public var name: String
    public var subtitle: String
    public var exercises: [TemplateExercise]
    public var estimatedMinutes: Int

    public init(
        id: UUID = UUID(),
        name: String,
        subtitle: String = "",
        exercises: [TemplateExercise],
        estimatedMinutes: Int = 45
    ) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.exercises = exercises
        self.estimatedMinutes = estimatedMinutes
    }
}

public enum WeightUnit: String, Codable, CaseIterable {
    case kg
    case lb

    public var label: String { rawValue }

    public func format(_ kg: Double) -> String {
        let value = self == .kg ? kg : kg * 2.20462
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = value.truncatingRemainder(dividingBy: 1) == 0 ? 0 : 1
        let num = formatter.string(from: NSNumber(value: value)) ?? "\(Int(value))"
        return "\(num) \(label)"
    }
}

public struct MuscleRecoveryStatus: Identifiable, Hashable {
    public var id: MuscleGroup { muscle }
    public let muscle: MuscleGroup
    /// 0.0 (completely fatigued) ... 1.0 (fully recovered).
    public let recoveryFraction: Double
    public let lastTrainedAt: Date?
    public let weeklySets: Int

    public var percentage: Int {
        Int((recoveryFraction * 100).rounded())
    }

    public var daysToRecover: Int {
        if recoveryFraction >= 0.99 { return 0 }
        let remainingFraction = 1.0 - recoveryFraction
        return max(1, Int(ceil(remainingFraction * (muscle.recoveryHours / 24.0))))
    }
}
