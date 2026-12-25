import Foundation

@MainActor
final class ExerciseStore: ObservableObject {
    @Published private(set) var exercises: [Exercise] = []
    @Published private(set) var videoPaths: [String: String] = [:]  // slug -> relative m3u8 path

    init() { load() }

    func load() {
        if let url = Bundle.main.url(forResource: "exercises", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([Exercise].self, from: data) {
            exercises = decoded.sorted { $0.name < $1.name }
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

    func hasVideo(_ exercise: Exercise) -> Bool { videoPaths[exercise.slug] != nil }

    func exercise(slug: String) -> Exercise? { exercises.first { $0.slug == slug } }
}
