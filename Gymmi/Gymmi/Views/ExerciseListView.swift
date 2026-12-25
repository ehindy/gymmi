import SwiftUI

struct ExerciseListView: View {
    @EnvironmentObject private var store: ExerciseStore
    @State private var search = ""
    @State private var muscle: String? = nil
    /// אם מוגדר, בחירת תרגיל קוראת לפונקציה במקום לפתוח פרטים (למשל הוספה לאימון).
    var onSelect: ((Exercise) -> Void)? = nil

    private var filtered: [Exercise] {
        store.exercises.filter { ex in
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
            }
        }
    }
}
