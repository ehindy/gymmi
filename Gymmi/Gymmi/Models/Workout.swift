import Foundation

struct WorkoutSet: Codable, Identifiable, Hashable {
    var id = UUID()
    var weightKg: Double = 0
    var reps: Int = 0
    var completed: Bool = false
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
    var date: Date = Date()
    var entries: [WorkoutEntry] = []
    var finishedAt: Date?

    var totalSets: Int { entries.reduce(0) { $0 + $1.sets.count } }
    var completedSets: Int { entries.reduce(0) { $0 + $1.sets.filter(\.completed).count } }
    var totalVolumeKg: Double {
        entries.flatMap(\.sets).filter(\.completed).reduce(0) { $0 + $1.weightKg * Double($1.reps) }
    }
}
