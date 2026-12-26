import SwiftUI

struct ExerciseListView: View {
    @EnvironmentObject private var store: ExerciseStore
    @EnvironmentObject private var workoutStore: WorkoutStore
    @State private var search = ""
    @State private var muscle: String? = nil
    @State private var equipment: String? = nil
    @State private var tag: String? = nil
    @State private var videoFilter: VideoFilter = .all
    @State private var favoritesOnly = false
    @State private var showExcluded = false
    @State private var sort: SortMode = .popularity

    enum VideoFilter: CaseIterable {
        case all, withVideo, noVideo
    }
    enum SortMode: CaseIterable {
        case popularity, name
    }
    /// אם מוגדר, בחירת תרגיל קוראת לפונקציה במקום לפתוח פרטים (למשל הוספה לאימון).
    var onSelect: ((Exercise) -> Void)? = nil

    private var hebrew: Bool { workoutStore.preferHebrew }

    private var filtered: [Exercise] {
        let result = store.exercises.filter { ex in
            (showExcluded || !workoutStore.isExcluded(ex.slug)) &&
            (!favoritesOnly || workoutStore.isFavorite(ex.slug)) &&
            (videoFilter == .all
                || (videoFilter == .withVideo && store.hasVideo(ex))
                || (videoFilter == .noVideo && !store.hasVideo(ex))) &&
            (muscle == nil || ex.primaryMuscles.contains(muscle!)) &&
            (equipment == nil || ex.equipmentOrBodyweight.contains(equipment!)) &&
            (tag == nil || ex.tags.contains(tag!)) &&
            (search.isEmpty || ex.name.localizedCaseInsensitiveContains(search)
                || ex.alternativeNames.contains { $0.localizedCaseInsensitiveContains(search) })
        }
        switch sort {
        case .popularity:
            return result.sorted {
                if $0.popularityValue != $1.popularityValue {
                    return $0.popularityValue > $1.popularityValue
                }
                return $0.name < $1.name
            }
        case .name:
            return result.sorted { $0.name < $1.name }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                filterRows
                List(filtered) { exercise in
                    if let onSelect {
                        Button { onSelect(exercise) } label: { row(exercise) }
                            .buttonStyle(.plain)
                    } else {
                        NavigationLink { ExerciseDetailView(exercise: exercise) } label: { row(exercise) }
                    }
                }
                .listStyle(.plain)
                Text(hebrew
                     ? "\(filtered.count) תרגילים · ל־\(store.videoPaths.count) מתוך \(store.exercises.count) יש וידאו"
                     : "\(filtered.count) exercises · \(store.videoPaths.count) of \(store.exercises.count) have video")
                    .font(.caption).foregroundStyle(.secondary)
                    .padding(.vertical, 6)
            }
            .navigationTitle(hebrew ? "תרגילים" : "Exercises")
            .searchable(text: $search, prompt: hebrew ? "חיפוש תרגילים" : "Search exercises")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Picker(hebrew ? "מיון" : "Sort", selection: $sort) {
                            Text(hebrew ? "פופולריות" : "Popularity").tag(SortMode.popularity)
                            Text(hebrew ? "שם" : "Name").tag(SortMode.name)
                        }
                        Toggle(hebrew ? "מועדפים בלבד" : "Favorites only", isOn: $favoritesOnly)
                        Toggle(hebrew ? "הצג מוחרגים" : "Show excluded", isOn: $showExcluded)
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                    }
                }
            }
        }
    }

    private var filterRows: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    chip(title: hebrew ? "מועדפים" : "Favorites",
                         selected: favoritesOnly) { favoritesOnly.toggle() }
                    chip(title: hebrew ? "עם וידאו" : "With video",
                         selected: videoFilter == .withVideo) {
                        videoFilter = videoFilter == .withVideo ? .all : .withVideo
                    }
                    chip(title: hebrew ? "בלי וידאו" : "No video",
                         selected: videoFilter == .noVideo) {
                        videoFilter = videoFilter == .noVideo ? .all : .noVideo
                    }
                    chip(title: hebrew ? "כל השרירים" : "All muscles", selected: muscle == nil) { muscle = nil }
                    ForEach(store.muscleGroups, id: \.self) { group in
                        chip(title: Exercise.displayName(for: group), selected: muscle == group) {
                            muscle = (muscle == group) ? nil : group
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 6)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    chip(title: hebrew ? "כל הציוד" : "All equipment", selected: equipment == nil) { equipment = nil }
                    ForEach(store.equipmentOptions, id: \.self) { option in
                        chip(title: Exercise.equipmentDisplayName(option), selected: equipment == option) {
                            equipment = (equipment == option) ? nil : option
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 6)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    chip(title: hebrew ? "כל הסגנונות" : "All styles", selected: tag == nil) { tag = nil }
                    ForEach(store.tagOptions, id: \.self) { option in
                        chip(title: Exercise.tagDisplayName(option), selected: tag == option) {
                            tag = (tag == option) ? nil : option
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 6)
            }
        }
    }

    private func chip(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(selected ? GymmiTheme.brandBlue : GymmiTheme.surfaceElevated)
                .foregroundStyle(selected ? Color.white : GymmiTheme.textPrimary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func row(_ exercise: Exercise) -> some View {
        HStack(spacing: 12) {
            ExerciseThumbnailView(slug: exercise.slug, size: 52)
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name).font(.body.weight(.medium))
                    .foregroundStyle(GymmiTheme.textPrimary)
                Text(exercise.primaryMuscles.map { Exercise.displayName(for: $0) }.joined(separator: ", "))
                    .font(.caption).foregroundStyle(.secondary)
                HStack(spacing: 6) {
                    Text(exercise.equipmentOrBodyweight.map { Exercise.equipmentDisplayName($0) }.joined(separator: ", "))
                        .font(.caption2).foregroundStyle(.secondary)
                    if exercise.isDoubleWeight {
                        badge("x2")
                    }
                    if exercise.isTimePrimary {
                        badge(hebrew ? "זמן" : "Time")
                    } else if exercise.isDistancePrimary {
                        badge(hebrew ? "מרחק" : "Distance")
                    }
                    if workoutStore.isExcluded(exercise.slug) {
                        badge(hebrew ? "מוחרג" : "Excluded")
                    }
                }
            }
            Spacer()
            if !store.hasVideo(exercise) {
                Label(hebrew ? "אין וידאו" : "No video", systemImage: "play.slash")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Color.secondary.opacity(0.15))
                    .clipShape(Capsule())
            }
            Button {
                workoutStore.toggleFavorite(exercise.slug)
                GymmiHaptics.selection()
            } label: {
                Image(systemName: workoutStore.isFavorite(exercise.slug) ? "star.fill" : "star")
                    .foregroundStyle(workoutStore.isFavorite(exercise.slug) ? GymmiTheme.bronze : GymmiTheme.textTertiary)
            }
            .buttonStyle(.plain)
        }
        .contentShape(Rectangle())
        .contextMenu {
            Button {
                workoutStore.toggleFavorite(exercise.slug)
            } label: {
                Label(workoutStore.isFavorite(exercise.slug)
                      ? (hebrew ? "הסר ממועדפים" : "Remove from Favorites")
                      : (hebrew ? "הוסף למועדפים" : "Add to Favorites"),
                      systemImage: "star")
            }
            Button(role: workoutStore.isExcluded(exercise.slug) ? nil : .destructive) {
                workoutStore.toggleExcluded(exercise.slug)
            } label: {
                Label(workoutStore.isExcluded(exercise.slug)
                      ? (hebrew ? "בטל החרגה" : "Include Exercise")
                      : (hebrew ? "החרג תרגיל" : "Exclude Exercise"),
                      systemImage: "nosign")
            }
        }
    }

    private func badge(_ text: String) -> some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(GymmiTheme.brandBlue)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(GymmiTheme.brandBlue.opacity(0.14))
            .clipShape(Capsule())
    }
}
