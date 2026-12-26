import SwiftUI
import AVKit

struct ExerciseDetailView: View {
    @EnvironmentObject private var store: ExerciseStore
    @EnvironmentObject private var workoutStore: WorkoutStore
    let exercise: Exercise
    @State private var player: AVPlayer?

    private var hebrew: Bool { workoutStore.preferHebrew }
    private var records: WorkoutStore.ExerciseRecords { workoutStore.records(slug: exercise.slug) }
    private var history: [(workout: Workout, entry: WorkoutEntry)] {
        workoutStore.exerciseHistory(slug: exercise.slug)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                videoSection
                HStack(alignment: .top, spacing: 12) {
                    ExerciseThumbnailView(slug: exercise.slug, size: 64)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(exercise.name).font(.title2.bold())
                        if !exercise.alternativeNames.isEmpty {
                            Text((hebrew ? "ידוע גם כ: " : "Also known as: ")
                                 + exercise.alternativeNames.joined(separator: ", "))
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Button {
                        workoutStore.toggleFavorite(exercise.slug)
                        GymmiHaptics.selection()
                    } label: {
                        Image(systemName: workoutStore.isFavorite(exercise.slug) ? "star.fill" : "star")
                            .font(.title3)
                            .foregroundStyle(workoutStore.isFavorite(exercise.slug) ? GymmiTheme.bronze : GymmiTheme.textTertiary)
                    }
                    .buttonStyle(.plain)
                }
                badgesRow
                recordsSection
                section(hebrew ? "שרירים עיקריים" : "Primary muscles", exercise.primaryMuscles)
                section(hebrew ? "שרירים משניים" : "Secondary muscles", exercise.secondaryMuscles)
                section(hebrew ? "ציוד" : "Equipment",
                        exercise.equipmentOrBodyweight.map { Exercise.equipmentDisplayName($0) },
                        rawValues: false)
                section(hebrew ? "סגנונות אימון" : "Training styles",
                        exercise.tags.map { Exercise.tagDisplayName($0) },
                        rawValues: false)
                LabeledContent(hebrew ? "נמדד לפי" : "Tracked by",
                               value: metricLabel)
                if exercise.defaultWeightKg != 0 {
                    LabeledContent(hebrew ? "משקל ברירת מחדל" : "Default weight",
                                   value: workoutStore.weightUnit.format(exercise.defaultWeightKg))
                }
                historySection
                similarSection
                Button(role: workoutStore.isExcluded(exercise.slug) ? nil : .destructive) {
                    workoutStore.toggleExcluded(exercise.slug)
                } label: {
                    Label(workoutStore.isExcluded(exercise.slug)
                          ? (hebrew ? "בטל החרגת תרגיל" : "Include Exercise")
                          : (hebrew ? "החרג תרגיל" : "Exclude Exercise"),
                          systemImage: "nosign")
                }
                .font(.subheadline.weight(.semibold))
            }
            .padding()
        }
        .background(GymmiTheme.background)
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { preparePlayer() }
        .onDisappear { player?.pause() }
    }

    private var metricLabel: String {
        switch exercise.primaryMetricValue {
        case "time": return hebrew ? "זמן" : "Time"
        case "distance": return hebrew ? "מרחק" : "Distance"
        default: return hebrew ? "חזרות" : "Reps"
        }
    }

    @ViewBuilder
    private var badgesRow: some View {
        let badges = badgeTexts
        if !badges.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(badges, id: \.self) { text in
                        Text(text)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(GymmiTheme.brandBlue)
                            .padding(.horizontal, 10).padding(.vertical, 5)
                            .background(GymmiTheme.brandBlue.opacity(0.14))
                            .clipShape(Capsule())
                    }
                }
            }
        }
    }

    private var badgeTexts: [String] {
        var result: [String] = []
        if exercise.isDoubleWeight {
            result.append(hebrew ? "משקל כפול x2 (לכל יד)" : "Double weight x2 (per hand)")
        }
        if exercise.isUnilateral {
            result.append(hebrew ? "צד אחד בכל פעם" : "Unilateral")
        }
        if exercise.isHalfReps {
            result.append(hebrew ? "חצי חזרה (שמאל+ימין = 1)" : "Half reps (L+R = 1)")
        }
        if exercise.allowsNegativeWeight {
            result.append(hebrew ? "משקל שלילי = סיוע" : "Negative weight = assistance")
        }
        if !exercise.allowsExternalWeight {
            result.append(hebrew ? "משקל גוף" : "Bodyweight")
        }
        return result
    }

    @ViewBuilder
    private var recordsSection: some View {
        let r = records
        if r.totalCompletedSets > 0 {
            VStack(alignment: .leading, spacing: 10) {
                Text(hebrew ? "שיאים אישיים" : "Personal Records").font(.headline)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    if r.maxWeightKg > 0 {
                        recordCard(hebrew ? "משקל מקסימלי" : "Max Weight",
                                   workoutStore.weightUnit.format(r.maxWeightKg))
                    }
                    if r.estimatedOneRepMaxKg > 0 {
                        recordCard(hebrew ? "1RM משוער" : "Estimated 1RM",
                                   workoutStore.weightUnit.format(r.estimatedOneRepMaxKg))
                    }
                    if r.maxReps > 0 {
                        recordCard(hebrew ? "חזרות מקסימום" : "Max Reps", "\(r.maxReps)")
                    }
                    if r.maxDurationSeconds > 0 {
                        recordCard(hebrew ? "זמן מקסימלי" : "Max Time",
                                   GymmiTheme.formatDuration(r.maxDurationSeconds))
                    }
                    if r.maxDistanceMeters > 0 {
                        recordCard(hebrew ? "מרחק מקסימלי" : "Max Distance",
                                   workoutStore.distanceUnitValue.format(meters: r.maxDistanceMeters))
                    }
                    if r.bestSetVolumeKg > 0 {
                        recordCard(hebrew ? "נפח סט מיטבי" : "Best Set Volume",
                                   workoutStore.weightUnit.format(r.bestSetVolumeKg))
                    }
                }
                if let last = r.lastPerformedAt {
                    Text((hebrew ? "בוצע לאחרונה: " : "Last performed: ")
                         + last.formatted(date: .abbreviated, time: .omitted)
                         + " · \(r.totalCompletedSets) " + (hebrew ? "סטים" : "sets"))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .gymmiCard()
        }
    }

    private func recordCard(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.caption).foregroundStyle(GymmiTheme.textSecondary)
            Text(value).font(.headline.monospacedDigit()).foregroundStyle(GymmiTheme.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(GymmiTheme.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    @ViewBuilder
    private var historySection: some View {
        let items = Array(history.prefix(10))
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(hebrew ? "היסטוריה" : "History").font(.headline)
                ForEach(items, id: \.workout.id) { item in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.workout.title).font(.subheadline.weight(.medium))
                            Text(item.workout.date.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(setSummary(item.entry))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(GymmiTheme.textSecondary)
                            .multilineTextAlignment(.trailing)
                    }
                    .padding(.vertical, 4)
                }
            }
            .gymmiCard()
        } else {
            Text(hebrew ? "רשום סטים כדי לראות היסטוריה." : "Log sets to view exercise history.")
                .font(.subheadline).foregroundStyle(.secondary)
        }
    }

    private func setSummary(_ entry: WorkoutEntry) -> String {
        entry.sets.filter { $0.completed }.map { set in
            if let seconds = set.durationSeconds, seconds > 0, set.reps == 0 {
                return GymmiTheme.formatDuration(seconds)
            }
            if let meters = set.distanceMeters, meters > 0, set.reps == 0 {
                return workoutStore.distanceUnitValue.format(meters: meters)
            }
            return "\(workoutStore.weightUnit.format(set.weightKg)) × \(set.reps)"
        }.joined(separator: " · ")
    }

    @ViewBuilder
    private var similarSection: some View {
        let similar = store.similar(to: exercise)
        if !similar.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(hebrew ? "תרגילים דומים" : "Similar Exercises").font(.headline)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(similar) { candidate in
                            NavigationLink {
                                ExerciseDetailView(exercise: candidate)
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    ExerciseThumbnailView(slug: candidate.slug, size: 84)
                                    Text(candidate.name)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(GymmiTheme.textPrimary)
                                        .lineLimit(2)
                                        .frame(width: 96, alignment: .leading)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var videoSection: some View {
        if let player {
            VideoPlayer(player: player)
                .aspectRatio(9 / 16, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 16))
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: 16).fill(GymmiTheme.surface)
                VStack(spacing: 10) {
                    ExerciseThumbnailView(slug: exercise.slug, size: 120)
                    Text(store.hasVideo(exercise)
                         ? (hebrew ? "הגדר כתובת שרת בפרופיל כדי להזרים את הסרטון." : "Set your server URL in Profile to stream this video.")
                         : (hebrew
                            ? "אין וידאו לתרגיל הזה. הוא אחד מ־88 התרגילים בספרייה שלא היה להם סרטון בשרת המקורי."
                            : "No video for this exercise. It is one of the 88 library exercises that had no video on the original server."))
                        .font(.subheadline).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            }
            .aspectRatio(4 / 3, contentMode: .fit)
        }
    }

    private func preparePlayer() {
        guard Config.isServerConfigured,
              let path = store.videoPaths[exercise.slug],
              let url = VideoURLBuilder.masterURL(relativePath: path) else { return }
        player = AVPlayer(url: url)
    }

    @ViewBuilder
    private func section(_ title: String, _ values: [String], rawValues: Bool = true) -> some View {
        if !values.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.headline)
                Text((rawValues ? values.map { Exercise.displayName(for: $0) } : values)
                        .joined(separator: ", "))
                    .foregroundStyle(.secondary)
            }
        }
    }
}
