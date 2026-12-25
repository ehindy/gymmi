import Foundation

/// שמירת אימונים מקומית כקובץ JSON בתיקיית Documents.
@MainActor
final class WorkoutStore: ObservableObject {
    @Published var workouts: [Workout] = [] { didSet { save() } }

    private var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("workouts.json")
    }

    init() {
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode([Workout].self, from: data) {
            workouts = decoded
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(workouts) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

    @discardableResult
    func startWorkout(title: String = "Workout") -> Workout {
        let workout = Workout(title: title)
        workouts.insert(workout, at: 0)
        return workout
    }

    func update(_ workout: Workout) {
        guard let idx = workouts.firstIndex(where: { $0.id == workout.id }) else { return }
        workouts[idx] = workout
    }

    func delete(_ workout: Workout) {
        workouts.removeAll { $0.id == workout.id }
    }
}
