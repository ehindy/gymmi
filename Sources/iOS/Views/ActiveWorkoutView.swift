import SwiftUI
import Combine

struct ActiveWorkoutView: View {
    @EnvironmentObject private var store: WorkoutStore
    @EnvironmentObject private var healthKit: HealthKitManager
    @Environment(\.dismiss) private var dismiss

    @State private var showExercisePicker = false
    @State private var showDiscardAlert = false
    @State private var selectedExercise: ExerciseDefinition = ExerciseCatalog.defaultExercises[0]
    @State private var pendingReps: Int = 10
    @State private var pendingWeightKg: Double = 40
    @State private var isWarmup: Bool = false

    @State private var restRemaining: Int = 0
    @State private var restTotal: Int = 90
    @State private var now: Date = .now

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            GymmiDuoSplit(spacing: 16) {
                ScrollView {
                    VStack(spacing: 16) {
                        telemetryBar
                        if restRemaining > 0 {
                            restTimerBanner
                        }
                        quickAddSetCard
                    }
                    .padding()
                }
            } secondary: {
                ScrollView {
                    loggedSetsSection
                        .padding()
                }
            }
            .background(GymmiTheme.background)
            .navigationTitle(store.activeWorkout?.title ?? (store.preferHebrew ? "אימון" : "Workout"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(store.preferHebrew ? "ביטול" : "Discard", role: .destructive) {
                        showDiscardAlert = true
                    }
                    .foregroundStyle(GymmiTheme.danger)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(store.preferHebrew ? "סיים" : "Finish") {
                        let finished = store.activeWorkout
                        store.finishActiveWorkout()
                        if let finished, !finished.sets.isEmpty {
                            Task { await healthKit.saveStrengthWorkout(finished) }
                        }
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
            .sheet(isPresented: $showExercisePicker) {
                ExercisePickerView { chosen in
                    selectedExercise = chosen
                    pendingWeightKg = store.lastWeight(for: chosen.id)
                }
            }
            .alert(store.preferHebrew ? "לבטל את האימון?" : "Discard workout?", isPresented: $showDiscardAlert) {
                Button(store.preferHebrew ? "המשך להתאמן" : "Keep Training", role: .cancel) {}
                Button(store.preferHebrew ? "מחק אימון" : "Discard", role: .destructive) {
                    store.discardActiveWorkout()
                    dismiss()
                }
            }
            .onReceive(ticker) { tick in
                now = tick
                if restRemaining > 0 {
                    restRemaining -= 1
                    RestCuePlayer.shared.handleRestTick(remaining: restRemaining, preferHebrew: store.preferHebrew)
                }
            }
            .onAppear {
                pendingWeightKg = store.lastWeight(for: selectedExercise.id)
            }
        }
    }

    private var telemetryBar: some View {
        HStack(spacing: 12) {
            MetricTile(
                title: store.preferHebrew ? "זמן" : "Elapsed",
                value: GymmiTheme.formatDuration(now.timeIntervalSince(store.activeWorkout?.startedAt ?? now)),
                accent: GymmiTheme.accent
            )
            MetricTile(
                title: "TVL",
                value: store.weightUnit.format(store.activeWorkout?.totalVolumeKg ?? 0),
                accent: GymmiTheme.accentBlue
            )
            MetricTile(
                title: store.preferHebrew ? "סטים" : "Sets",
                value: "\(store.activeWorkout?.workingSetCount ?? 0)",
                accent: .white
            )
        }
    }

    private var restTimerBanner: some View {
        HStack(spacing: 16) {
            RestTimerRing(remaining: restRemaining, total: restTotal, lineWidth: 6)
                .frame(width: 68, height: 68)
            VStack(alignment: .leading, spacing: 4) {
                Text(store.preferHebrew ? "זמן מנוחה" : "Rest Timer")
                    .font(.headline)
                    .foregroundStyle(GymmiTheme.textPrimary)
                Text(store.preferHebrew ? "התאושש לפני הסט הבא" : "Recover before your next set")
                    .font(.caption)
                    .foregroundStyle(GymmiTheme.textSecondary)
            }
            Spacer()
            Button {
                restRemaining = 0
            } label: {
                Text(store.preferHebrew ? "דלג" : "Skip")
                    .font(.subheadline.bold())
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(GymmiTheme.surfaceElevated)
                    .clipShape(Capsule())
            }
        }
        .gymmiCard(elevated: true)
    }

    private var quickAddSetCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.exerciseName(selectedExercise))
                        .font(.title3.bold())
                    Text(store.preferHebrew ? selectedExercise.primaryMuscle.hebrewName : selectedExercise.primaryMuscle.displayName)
                        .font(.caption)
                        .foregroundStyle(GymmiTheme.textSecondary)
                }
                Spacer()
                Button {
                    showExercisePicker = true
                } label: {
                    Text(store.preferHebrew ? "החלף תרגיל" : "Change")
                        .font(.caption.bold())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(GymmiTheme.surfaceElevated)
                        .foregroundStyle(GymmiTheme.accentBlue)
                        .clipShape(Capsule())
                }
            }

            HStack(spacing: 12) {
                StepperCard(
                    label: store.preferHebrew ? "חזרות" : "Reps",
                    value: "\(pendingReps)",
                    onMinus: { pendingReps = max(1, pendingReps - 1) },
                    onPlus: { pendingReps += 1 }
                )
                StepperCard(
                    label: store.preferHebrew ? "משקל (\(store.weightUnit.label))" : "Weight (\(store.weightUnit.label))",
                    value: store.weightUnit.format(pendingWeightKg).replacingOccurrences(of: " \(store.weightUnit.label)", with: ""),
                    onMinus: { pendingWeightKg = max(0, pendingWeightKg - 2.5) },
                    onPlus: { pendingWeightKg += 2.5 }
                )
            }

            Toggle(store.preferHebrew ? "סט חימום" : "Warm-up set", isOn: $isWarmup)
                .font(.subheadline)
                .tint(GymmiTheme.warning)

            Button {
                store.addSet(
                    exercise: selectedExercise,
                    reps: pendingReps,
                    weightKg: pendingWeightKg,
                    isWarmup: isWarmup
                )
                isWarmup = false
                restTotal = store.defaultRestSeconds
                restRemaining = store.defaultRestSeconds
            } label: {
                Label(store.preferHebrew ? "שמור סט" : "Log Set", systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(GymmiTheme.accent)
                    .foregroundStyle(.black)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
        .gymmiCard()
    }

    @ViewBuilder
    private var loggedSetsSection: some View {
        if let grouped = store.activeWorkout?.groupedExercises, !grouped.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(store.preferHebrew ? "סטים שהוקלטו" : "Logged Sets")
                    .font(.headline)
                    .foregroundStyle(GymmiTheme.textPrimary)

                ForEach(grouped, id: \.exerciseId) { group in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(group.name)
                            .font(.subheadline.bold())
                            .foregroundStyle(GymmiTheme.accent)

                        ForEach(group.sets) { set in
                            HStack {
                                Text(set.isWarmup ? "W" : "#\(set.setIndex)")
                                    .font(.caption.monospacedDigit().bold())
                                    .foregroundStyle(set.isWarmup ? GymmiTheme.warning : GymmiTheme.textSecondary)
                                    .frame(width: 28, alignment: .leading)
                                Text("\(set.reps) × \(store.weightUnit.format(set.weightKg))")
                                    .font(.subheadline.monospacedDigit().weight(.semibold))
                                if set.isAutoDetected {
                                    Image(systemName: "applewatch")
                                        .font(.caption2)
                                        .foregroundStyle(GymmiTheme.accentBlue)
                                }
                                Spacer()
                                Button(role: .destructive) {
                                    store.removeSet(id: set.id)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.caption)
                                        .foregroundStyle(GymmiTheme.textTertiary)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .gymmiCard()
                }
            }
        } else {
            VStack(spacing: 8) {
                Image(systemName: "list.clipboard")
                    .font(.largeTitle)
                    .foregroundStyle(GymmiTheme.textTertiary)
                Text(store.preferHebrew ? "הסטים שתוסיף יופיעו כאן" : "Logged sets will appear here")
                    .font(.subheadline)
                    .foregroundStyle(GymmiTheme.textSecondary)
            }
            .frame(maxWidth: .infinity, minHeight: 160)
            .gymmiCard()
        }
    }
}

struct StepperCard: View {
    let label: String
    let value: String
    let onMinus: () -> Void
    let onPlus: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Text(label)
                .font(.caption)
                .foregroundStyle(GymmiTheme.textSecondary)
            HStack {
                Button(action: onMinus) {
                    Image(systemName: "minus.circle.fill")
                        .font(.title2)
                        .foregroundStyle(GymmiTheme.textSecondary)
                }
                Spacer()
                Text(value)
                    .font(.title3.monospacedDigit().bold())
                    .foregroundStyle(GymmiTheme.textPrimary)
                Spacer()
                Button(action: onPlus) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundStyle(GymmiTheme.accent)
                }
            }
        }
        .padding(12)
        .background(GymmiTheme.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct ExercisePickerView: View {
    @EnvironmentObject private var store: WorkoutStore
    @Environment(\.dismiss) private var dismiss
    let onSelect: (ExerciseDefinition) -> Void

    @State private var searchText: String = ""
    @State private var selectedMuscle: MuscleGroup?

    private var filtered: [ExerciseDefinition] {
        store.allExercises.filter { exercise in
            let matchesMuscle = selectedMuscle == nil || exercise.primaryMuscle == selectedMuscle
            let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let matchesQuery = q.isEmpty ||
                exercise.name.lowercased().contains(q) ||
                exercise.hebrewName.lowercased().contains(q) ||
                exercise.aliases.contains(where: { $0.lowercased().contains(q) })
            return matchesMuscle && matchesQuery
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            FilterChip(title: store.preferHebrew ? "הכל" : "All", isSelected: selectedMuscle == nil) {
                                selectedMuscle = nil
                            }
                            ForEach(MuscleGroup.allCases) { muscle in
                                FilterChip(
                                    title: store.preferHebrew ? muscle.hebrewName : muscle.displayName,
                                    isSelected: selectedMuscle == muscle
                                ) {
                                    selectedMuscle = muscle
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowInsets(EdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 12))
                    .listRowBackground(Color.clear)
                }

                ForEach(filtered) { exercise in
                    Button {
                        onSelect(exercise)
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: exercise.equipment.symbolName)
                                .foregroundStyle(GymmiTheme.accent)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(store.exerciseName(exercise))
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(GymmiTheme.textPrimary)
                                Text(store.preferHebrew ? exercise.primaryMuscle.hebrewName : exercise.primaryMuscle.displayName)
                                    .font(.caption)
                                    .foregroundStyle(GymmiTheme.textSecondary)
                            }
                            Spacer()
                            if exercise.trackingMode == .autoDetected {
                                Label("Watch", systemImage: "applewatch")
                                    .font(.caption2)
                                    .foregroundStyle(GymmiTheme.accentBlue)
                            }
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: store.preferHebrew ? "חיפוש תרגיל..." : "Search exercises...")
            .navigationTitle(store.preferHebrew ? "בחר תרגיל" : "Select Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(store.preferHebrew ? "סגור" : "Close") { dismiss() }
                }
            }
        }
    }
}

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption.bold())
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? GymmiTheme.accent : GymmiTheme.surface)
                .foregroundStyle(isSelected ? .black : .white)
                .clipShape(Capsule())
        }
    }
}
