import Foundation

@MainActor
final class ExerciseStore: ObservableObject {
    @Published private(set) var exercises: [Exercise] = []
    @Published private(set) var videoPaths: [String: String] = [:]  // slug -> relative m3u8 path
    private var bySlug: [String: Exercise] = [:]

    init() { load() }

    func load() {
        if let url = Bundle.main.url(forResource: "exercises", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([Exercise].self, from: data) {
            exercises = decoded.sorted { $0.name < $1.name }
            bySlug = Dictionary(decoded.map { ($0.slug, $0) }, uniquingKeysWith: { first, _ in first })
        }
        if let url = Bundle.main.url(forResource: "video-links", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([String: String].self, from: data) {
            videoPaths = decoded
        }
    }

    var muscleGroups: [String] {
        Array(Set(exercises.flatMap(\.primaryMuscles))).sorted()
    }

    /// Equipment filter values present in the library, including
    /// "bodyweight" for the 116 exercises with no equipment token.
    var equipmentOptions: [String] {
        let all = Set(exercises.flatMap(\.equipmentOrBodyweight))
        let order = ["bodyweight", "dumbbells", "barbell", "cables", "machine",
                     "kettlebell", "bands", "smithMachine", "ezBar", "trapBar",
                     "suspensionTrainer", "stabilityBall", "balanceTrainer",
                     "medicineBall", "other"]
        return order.filter { all.contains($0) }
    }

    /// Training-style tags (ts) present in the library.
    var tagOptions: [String] {
        Array(Set(exercises.flatMap(\.tags))).sorted()
    }

    func hasVideo(_ exercise: Exercise) -> Bool { videoPaths[exercise.slug] != nil }

    func exercise(slug: String) -> Exercise? { bySlug[slug] }

    /// Similar exercises: shared primary muscle first, then shared
    /// equipment/tags, ranked by popularity (original "Similar Exercises").
    func similar(to exercise: Exercise, limit: Int = 6) -> [Exercise] {
        let primary = Set(exercise.primaryMuscles)
        let equipment = Set(exercise.equipmentOrBodyweight)
        let tags = Set(exercise.tags)
        return exercises
            .filter { $0.slug != exercise.slug && !primary.isDisjoint(with: $0.primaryMuscles) }
            .map { candidate -> (Exercise, Int) in
                var score = candidate.popularityValue
                score += 40 * Set(candidate.primaryMuscles).intersection(primary).count
                score += 15 * Set(candidate.equipmentOrBodyweight).intersection(equipment).count
                score += 5 * Set(candidate.tags).intersection(tags).count
                if candidate.primaryMetricValue == exercise.primaryMetricValue { score += 10 }
                return (candidate, score)
            }
            .sorted { $0.1 > $1.1 }
            .prefix(limit)
            .map { $0.0 }
    }
}
