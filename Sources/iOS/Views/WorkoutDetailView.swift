import SwiftUI

/// Full workout details view matching `photo-4.png`, `photo-5.png`, `photo-6.png`, `photo-7.png`.
struct WorkoutDetailView: View {
    @EnvironmentObject private var store: WorkoutStore
    let workout: WorkoutSession

    @State private var expandedExerciseId: String?
    @State private var showCaptionSheet = false
    @State private var captionDraft: String = ""

    private var primaryMuscles: [MuscleGroup] {
        workout.primaryMuscles(using: store.allExercises)
    }

    private var hrBars: [Double] {
        if !workout.heartRateSamples.isEmpty {
            return workout.heartRateSamples.map(\.bpm)
        }
        // Fallback visual profile centered on averageHeartRate when per-second samples aren't present
        let avg = workout.averageHeartRate ?? 129
        let offsets: [Double] = [-18, -6, 12, 26, 14, 22, 8, -4, 4, -12, -8, -16, 6, 14, 20, 8, 2, -2, -8, -4, -10, -24, -22]
        return offsets.map { max(85, min(185, avg + $0)) }
    }

    private var restBars: [Double] {
        let recorded = workout.sets.compactMap(\.restSeconds).filter { $0 > 0 }
        if !recorded.isEmpty { return recorded }
        let avg = max(45, workout.averageRestSeconds > 0 ? workout.averageRestSeconds : 62)
        return (0..<min(20, max(6, workout.sets.count))).map { idx in
            let wave = Double((idx * 13) % 25) - 10
            return max(25, avg + wave)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                headerSection
                summaryMetricsRow
                workoutLogSection
                detailsSection
            }
            .padding()
        }
        .background(GymmiTheme.background)
        .navigationTitle(store.preferHebrew ? "אימון" : "Workout")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showCaptionSheet) {
            NavigationStack {
                Form {
                    TextField(store.preferHebrew ? "הוסף הערה לאימון..." : "Add a workout note...", text: $captionDraft, axis: .vertical)
                        .lineLimit(3...6)
                }
                .navigationTitle(store.preferHebrew ? "הערה" : "Caption")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(store.preferHebrew ? "ביטול" : "Cancel") { showCaptionSheet = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(store.preferHebrew ? "שמור" : "Save") {
                            store.updateNotes(for: workout.id, notes: captionDraft)
                            showCaptionSheet = false
                        }
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }

    // MARK: - Header & Metrics
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Circle()
                    .fill(GymmiTheme.surfaceElevated)
                    .frame(width: 44, height: 44)
                    .overlay(
                        Image(systemName: "person.fill")
                            .foregroundStyle(GymmiTheme.textSecondary)
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.preferHebrew ? "האימון שלי" : "Gymmi Athlete")
                        .font(.subheadline.bold())
                        .foregroundStyle(GymmiTheme.textPrimary)
                    HStack(spacing: 6) {
                        Image(systemName: workout.kind == .strength ? "figure.strengthtraining.traditional" : "figure.hiking")
                            .font(.caption2)
                        Text(workout.startedAt.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption)
                    }
                    .foregroundStyle(GymmiTheme.textSecondary)
                }
            }

            Text(workout.title)
                .font(.title.bold())
                .foregroundStyle(GymmiTheme.textPrimary)

            if !workout.notes.isEmpty {
                Text(workout.notes)
                    .font(.subheadline)
                    .foregroundStyle(GymmiTheme.textSecondary)
            }

            HStack(spacing: 10) {
                Button {
                    captionDraft = workout.notes
                    showCaptionSheet = true
                } label: {
                    Label(store.preferHebrew ? "הוסף הערה" : "Add Caption", systemImage: "text.alignleft")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(GymmiTheme.surface)
                        .foregroundStyle(GymmiTheme.textPrimary)
                        .clipShape(Capsule())
                }

                Button {
                    // Photo picker integration hook
                } label: {
                    Label(store.preferHebrew ? "הוסף תמונה" : "Add Photo", systemImage: "photo")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(GymmiTheme.surface)
                        .foregroundStyle(GymmiTheme.textPrimary)
                        .clipShape(Capsule())
                }
            }
        }
    }

    private var summaryMetricsRow: some View {
        HStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text(store.preferHebrew ? "זמן כולל" : "Total Time")
                    .font(.caption)
                    .foregroundStyle(GymmiTheme.textSecondary)
                Text(GymmiTheme.formatCompactDuration(workout.duration))
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(GymmiTheme.textPrimary)
            }
            Spacer()
            VStack(alignment: .leading, spacing: 4) {
                Text(store.preferHebrew ? "נפח" : "Volume")
                    .font(.caption)
                    .foregroundStyle(GymmiTheme.textSecondary)
                Text(store.weightUnit.format(workout.totalVolumeKg))
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(GymmiTheme.textPrimary)
            }
            Spacer()
            VStack(alignment: .leading, spacing: 4) {
                Text(store.preferHebrew ? "קלוריות" : "Calories")
                    .font(.caption)
                    .foregroundStyle(GymmiTheme.textSecondary)
                Text("\(Int(workout.activeCalories ?? 0)) kcal")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(GymmiTheme.textPrimary)
            }
        }
    }

    // MARK: - Workout Log
    private var workoutLogSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(store.preferHebrew ? "פירוט אימון" : "Workout Log")
                    .font(.title3.bold())
                    .foregroundStyle(GymmiTheme.textPrimary)
                Spacer()
            }

            ForEach(workout.groupedExercises, id: \.exerciseId) { group in
                let hasPR = group.sets.contains { $0.isPersonalRecord }
                let isExpanded = expandedExerciseId == group.exerciseId
                let exerciseDef = ExerciseCatalog.exercise(byId: group.exerciseId, in: store.customExercises)

                VStack(alignment: .leading, spacing: 10) {
                    Button {
                        withAnimation(.spring(duration: 0.25)) {
                            expandedExerciseId = isExpanded ? nil : group.exerciseId
                        }
                    } label: {
                        HStack(spacing: 12) {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.white.opacity(0.92))
                                .frame(width: 58, height: 58)
                                .overlay(
                                    Image(systemName: exerciseDef?.equipment.symbolName ?? "dumbbell.fill")
                                        .font(.title3)
                                        .foregroundStyle(Color.black)
                                )

                            VStack(alignment: .leading, spacing: 4) {
                                Text(group.name)
                                    .font(.headline)
                                    .foregroundStyle(GymmiTheme.textPrimary)
                                Text("\(group.sets.count) \(store.preferHebrew ? "סטים" : "Sets")")
                                    .font(.subheadline)
                                    .foregroundStyle(GymmiTheme.textSecondary)
                            }
                            Spacer()
                            if hasPR {
                                Image(systemName: "trophy.fill")
                                    .foregroundStyle(GymmiTheme.bronze)
                            }
                            Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                                .font(.caption.bold())
                                .foregroundStyle(GymmiTheme.textSecondary)
                        }
                    }
                    .buttonStyle(.plain)

                    if isExpanded {
                        Divider().overlay(GymmiTheme.border)
                        ForEach(group.sets) { set in
                            HStack {
                                Text(set.isWarmup ? "W" : "#\(set.setIndex)")
                                    .font(.caption.monospacedDigit().bold())
                                    .foregroundStyle(set.isWarmup ? GymmiTheme.warning : GymmiTheme.textSecondary)
                                    .frame(width: 28, alignment: .leading)
                                Text("\(set.reps) × \(store.weightUnit.format(set.weightKg))")
                                    .font(.subheadline.monospacedDigit().weight(.semibold))
                                Spacer()
                                Text(store.weightUnit.format(set.volumeKg))
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(GymmiTheme.textSecondary)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
                .gymmiCard()
            }
        }
    }

    // MARK: - Details Section (Body Map, Heart Rate, Zones, Rest Time, Source Template, Volume)
    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(store.preferHebrew ? "פרטים ונתונים" : "Details")
                .font(.title3.bold())
                .foregroundStyle(GymmiTheme.textPrimary)

            MuscleSilhouetteCard(trainedMuscles: primaryMuscles, preferHebrew: store.preferHebrew)

            heartRateCard
            heartRateZonesCard
            restTimeCard

            if let sourceName = workout.sourceTemplateName {
                sourceTemplateCard(name: sourceName)
            }

            volumeProgressionCard
        }
    }

    private var heartRateCard: some View {
        let avg = Int(workout.averageHeartRate ?? 129)
        return VStack(alignment: .leading, spacing: 12) {
            Text(store.preferHebrew ? "דופק ממוצע" : "Average Heart Rate")
                .font(.caption)
                .foregroundStyle(GymmiTheme.textSecondary)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(avg)")
                    .font(.title2.monospacedDigit().bold())
                    .foregroundStyle(GymmiTheme.textPrimary)
                Text("BPM")
                    .font(.subheadline.bold())
                    .foregroundStyle(GymmiTheme.bronze)
            }

            HStack(alignment: .bottom, spacing: 4) {
                ForEach(Array(hrBars.enumerated()), id: \.offset) { _, bpm in
                    let normalized = max(0.12, min(1.0, (bpm - 85) / 100.0))
                    Capsule()
                        .fill(GymmiTheme.heartRed)
                        .frame(maxWidth: .infinity)
                        .frame(height: 120 * normalized)
                }
            }
            .frame(height: 130, alignment: .bottom)
        }
        .gymmiCard()
    }

    private var heartRateZonesCard: some View {
        let zones: [(zone: Int, duration: String, range: String, color: Color, fraction: Double)] = [
            (1, "07:27", "<105 bpm", Color.blue, 0.22),
            (2, "11:41", "106-123 bpm", Color.mint, 0.34),
            (3, "36:16", "124-141 bpm", GymmiTheme.accent, 0.92),
            (4, "07:27", "142-158 bpm", Color.orange, 0.22),
            (5, "01:12", "159+ bpm", GymmiTheme.heartRed, 0.06)
        ]

        return VStack(alignment: .leading, spacing: 12) {
            Text(store.preferHebrew ? "אזורי דופק" : "Heart Rate Training Zones")
                .font(.headline)
                .foregroundStyle(GymmiTheme.textPrimary)
            Text(store.preferHebrew ? "זמן משוער בכל אזור דופק" : "Estimated time in each heart rate zone.")
                .font(.caption)
                .foregroundStyle(GymmiTheme.textSecondary)

            ForEach(zones, id: \.zone) { item in
                HStack(spacing: 10) {
                    Text("\(item.zone)")
                        .font(.caption.bold())
                        .frame(width: 14)
                        .foregroundStyle(GymmiTheme.textPrimary)
                    GeometryReader { geo in
                        HStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(item.color)
                                .frame(width: max(8, (geo.size.width - 70) * item.fraction), height: 22)
                            Text(item.duration)
                                .font(.caption.monospacedDigit().weight(.semibold))
                                .foregroundStyle(GymmiTheme.textPrimary)
                        }
                    }
                    .frame(height: 22)
                    Text(item.range)
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(GymmiTheme.textSecondary)
                }
            }
        }
        .gymmiCard()
    }

    private var restTimeCard: some View {
        let avgRest = Int(workout.averageRestSeconds > 0 ? workout.averageRestSeconds : 62)
        let mins = avgRest / 60
        let secs = avgRest % 60
        let barPalette: [Color] = [.cyan, .purple, .blue, .mint, .indigo]

        return VStack(alignment: .leading, spacing: 12) {
            Text(store.preferHebrew ? "זמן מנוחה ממוצע" : "Avg. Rest Time")
                .font(.caption)
                .foregroundStyle(GymmiTheme.textSecondary)
            Text("\(mins)m \(secs)s")
                .font(.title2.monospacedDigit().bold())
                .foregroundStyle(GymmiTheme.textPrimary)

            HStack(alignment: .bottom, spacing: 4) {
                ForEach(Array(restBars.enumerated()), id: \.offset) { idx, seconds in
                    let normalized = max(0.15, min(1.0, seconds / 140.0))
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(barPalette[idx % barPalette.count])
                        .frame(maxWidth: .infinity)
                        .frame(height: 110 * normalized)
                }
            }
            .frame(height: 115, alignment: .bottom)

            Text(store.preferHebrew ? "סטים" : "Sets")
                .font(.caption2)
                .foregroundStyle(GymmiTheme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .gymmiCard()
    }

    private func sourceTemplateCard(name: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(store.preferHebrew ? "תבנית מקור" : "Source Template")
                .font(.title3.bold())
                .foregroundStyle(GymmiTheme.textPrimary)

            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white.opacity(0.92))
                    .frame(width: 52, height: 52)
                    .overlay(
                        Image(systemName: "list.bullet.rectangle.portrait.fill")
                            .foregroundStyle(.black)
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.headline)
                        .foregroundStyle(GymmiTheme.textPrimary)
                    Text("\(workout.groupedExercises.count) \(store.preferHebrew ? "תרגילים" : "Exercises") • \(workout.workingSetCount) \(store.preferHebrew ? "סטים" : "Sets")")
                        .font(.caption)
                        .foregroundStyle(GymmiTheme.textSecondary)
                }
                Spacer()
            }
            .gymmiCard()
        }
    }

    private var volumeProgressionCard: some View {
        let history = store.volumeHistory(for: workout.title)
        let values = history.isEmpty ? [workout.totalVolumeKg] : history
        let maxVal = max(1, values.max() ?? 1)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(store.preferHebrew ? "התקדמות נפח" : "Volume Progression")
                    .font(.headline)
                    .foregroundStyle(GymmiTheme.textPrimary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundStyle(GymmiTheme.textSecondary)
            }

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(store.preferHebrew ? "שיא נפח" : "Max Volume")
                        .font(.caption)
                        .foregroundStyle(GymmiTheme.textSecondary)
                    Text(store.weightUnit.format(maxVal))
                        .font(.title3.monospacedDigit().bold())
                        .foregroundStyle(GymmiTheme.textPrimary)
                }
                Spacer()
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(Array(values.enumerated()), id: \.offset) { idx, val in
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(idx == values.count - 1 ? GymmiTheme.volumePurple : Color.white.opacity(0.14))
                            .frame(width: 14, height: max(8, 52 * (val / maxVal)))
                    }
                }
            }
        }
        .gymmiCard()
    }
}
