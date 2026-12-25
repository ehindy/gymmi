import SwiftUI

struct ExerciseListView: View {
    @EnvironmentObject private var store: ExerciseStore
    @EnvironmentObject private var workoutStore: WorkoutStore
    @State private var search = ""
    @State private var muscle: String? = nil
    @State private var videoFilter: VideoFilter = .all

    enum VideoFilter: CaseIterable {
        case all, withVideo, noVideo
    }
    /// אם מוגדר, בחירת תרגיל קוראת לפונקציה במקום לפתוח פרטים (למשל הוספה לאימון).
    var onSelect: ((Exercise) -> Void)? = nil

    private var filtered: [Exercise] {
        store.exercises.filter { ex in
            (videoFilter == .all
                || (videoFilter == .withVideo && store.hasVideo(ex))
                || (videoFilter == .noVideo && !store.hasVideo(ex))) &&
            (muscle == nil || ex.primaryMuscles.contains(muscle!)) &&
            (search.isEmpty || ex.name.localizedCaseInsensitiveContains(search)
                || ex.alternativeNames.contains { $0.localizedCaseInsensitiveContains(search) })
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        chip(title: workoutStore.preferHebrew ? "עם וידאו" : "With video",
                             selected: videoFilter == .withVideo) {
                            videoFilter = videoFilter == .withVideo ? .all : .withVideo
                        }
                        chip(title: workoutStore.preferHebrew ? "בלי וידאו" : "No video",
                             selected: videoFilter == .noVideo) {
                            videoFilter = videoFilter == .noVideo ? .all : .noVideo
                        }
                        chip(title: "All", selected: muscle == nil) { muscle = nil }
                        ForEach(store.muscleGroups, id: \.self) { group in
                            chip(title: Exercise.displayName(for: group), selected: muscle == group) {
                                muscle = (muscle == group) ? nil : group
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                }
                List(filtered) { exercise in
                    if let onSelect {
                        Button { onSelect(exercise) } label: { row(exercise) }
                    } else {
                        NavigationLink { ExerciseDetailView(exercise: exercise) } label: { row(exercise) }
                    }
                }
                .listStyle(.plain)
                Text(workoutStore.preferHebrew
                     ? "\(filtered.count) תרגילים · ל־\(store.videoPaths.count) מתוך \(store.exercises.count) יש וידאו"
                     : "\(filtered.count) exercises · \(store.videoPaths.count) of \(store.exercises.count) have video")
                    .font(.caption).foregroundStyle(.secondary)
                    .padding(.vertical, 6)
            }
            .navigationTitle("Exercises")
            .searchable(text: $search, prompt: "Search exercises")
        }
    }

    private func chip(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(selected ? Color.accentColor : Color.secondary.opacity(0.2))
                .foregroundStyle(selected ? Color.black : Color.primary)
                .clipShape(Capsule())
        }
    }

    private func row(_ exercise: Exercise) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name).font(.body.weight(.medium))
                Text(exercise.primaryMuscles.map { Exercise.displayName(for: $0) }.joined(separator: ", "))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if store.hasVideo(exercise) {
                Image(systemName: "play.circle.fill").foregroundStyle(.secondary)
            } else {
                Label(workoutStore.preferHebrew ? "אין וידאו" : "No video", systemImage: "play.slash")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Color.secondary.opacity(0.15))
                    .clipShape(Capsule())
            }
        }
    }
}
