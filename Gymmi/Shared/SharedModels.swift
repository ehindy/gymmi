import Foundation

// MARK: - Shared types between iPhone and Apple Watch targets
// This file is compiled into BOTH targets (see project.pbxproj).

/// Lightweight exercise descriptor sent from iPhone to Watch.
struct WatchExercise: Codable, Identifiable, Hashable {
    var slug: String
    var name: String
    var primaryMuscle: String?
    var targetReps: Int?
    var targetSets: Int?
    var id: String { slug }

    /// Small built-in starter list so the watch works standalone,
    /// before the iPhone sends a full workout plan.
    static let starters: [WatchExercise] = [
        WatchExercise(slug: "barbellBenchPress", name: "Bench Press", primaryMuscle: "chest", targetReps: 10, targetSets: 4),
        WatchExercise(slug: "barbellBackSquat", name: "Back Squat", primaryMuscle: "quadriceps", targetReps: 8, targetSets: 4),
        WatchExercise(slug: "barbellDeadlift", name: "Barbell Deadlift", primaryMuscle: "glutes", targetReps: 5, targetSets: 3),
        WatchExercise(slug: "dumbbellBicepCurl", name: "Bicep Curl", primaryMuscle: "biceps", targetReps: 12, targetSets: 3),
        WatchExercise(slug: "pushUp", name: "Push-Up", primaryMuscle: "chest", targetReps: 15, targetSets: 3),
        WatchExercise(slug: "pullUp", name: "Pull-Up", primaryMuscle: "lats", targetReps: 8, targetSets: 3),
        WatchExercise(slug: "dumbbellOverheadPress", name: "Dumbbell Shoulder Press", primaryMuscle: "shoulders", targetReps: 10, targetSets: 3),
        WatchExercise(slug: "jumpRope", name: "Jump Rope", primaryMuscle: "calves", targetReps: 100, targetSets: 3)
    ]
}

/// Live metrics streamed Watch -> iPhone during a workout.
struct WatchLiveMetrics: Codable {
    var heartRateBPM: Double
    var activeEnergyKcal: Double
    var elapsedSeconds: Double
    var currentExerciseSlug: String?
    var currentReps: Int
    var completedSets: Int
    var isPaused: Bool
    var timestamp: Date
}

/// Events exchanged over WatchConnectivity.
/// Encoded as JSON Data inside the WCSession message dictionary under key "payload".
enum WorkoutMessage: Codable {
    /// iPhone -> Watch: today's plan (ordered exercises).
    case plan([WatchExercise])
    /// iPhone -> Watch: select this exercise now.
    case selectExercise(WatchExercise)
    /// Watch -> iPhone: live metrics update.
    case metrics(WatchLiveMetrics)
    /// Watch -> iPhone: a set was completed with this many reps.
    case setCompleted(exerciseSlug: String, reps: Int, setIndex: Int)
    /// Watch -> iPhone: workout ended.
    case workoutEnded(totalSets: Int, durationSeconds: Double)

    static let payloadKey = "gymmiPayload"

    func encodedDictionary() -> [String: Any] {
        guard let data = try? JSONEncoder().encode(self) else { return [:] }
        return [Self.payloadKey: data]
    }

    static func decode(from dictionary: [String: Any]) -> WorkoutMessage? {
        guard let data = dictionary[payloadKey] as? Data else { return nil }
        return try? JSONDecoder().decode(WorkoutMessage.self, from: data)
    }
}
