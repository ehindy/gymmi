import SwiftUI

struct WorkoutView: View {
    @EnvironmentObject private var workoutStore: WorkoutStore
    @EnvironmentObject private var phoneConnectivity: PhoneConnectivityManager
    @State private var activeWorkout: Workout?

    var body: some View {
        NavigationStack {
            List {
                if let metrics = phoneConnectivity.latestMetrics {
                    Section("Apple Watch — Live") {
                        HStack(spacing: 16) {
                            Label("\(Int(metrics.heartRateBPM)) bpm", systemImage: "heart.fill")
                                .foregroundStyle(.red)
                            Label("\(metrics.currentReps) reps", systemImage: "repeat")
                            Label("\(metrics.completedSets) sets", systemImage: "checkmark.circle")
                        }
                        .font(.subheadline)
                        if let slug = metrics.currentExerciseSlug {
                            Text(slug).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                Section {
                    Button {
                        activeWorkout = workoutStore.startWorkout()
                    } label: {
                        Label("Start Empty Workout", systemImage: "plus.circle.fill")
                            .font(.headline)
                    }
                }
                Section("History") {
                    if workoutStore.workouts.isEmpty {
                        Text("No workouts yet. Start your first one above.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(workoutStore.workouts) { workout in
                        NavigationLink {
                            WorkoutDetailView(workout: workout)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(workout.title).font(.body.weight(.medium))
                                Text("\(workout.date.formatted(date: .abbreviated, time: .shortened)) · \(workout.entries.count) exercises · \(workout.completedSets)/\(workout.totalSets) sets")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onDelete { offsets in
                        offsets.map { workoutStore.workouts[$0] }.forEach(workoutStore.delete)
                    }
                }
            }
            .navigationTitle("Workout")
            .sheet(item: $activeWorkout) { workout in
                NavigationStack { WorkoutDetailView(workout: workout) }
            }
        }
    }
}

struct WorkoutDetailView: View {
    @EnvironmentObject private var workoutStore: WorkoutStore
    @State var workout: Workout
    @State private var showingPicker = false

    var body: some View {
        List {
            ForEach($workout.entries) { $entry in
                Section(entry.exerciseName) {
                    ForEach($entry.sets) { $set in
                        HStack {
                            Button {
                                set.completed.toggle(); persist()
                            } label: {
                                Image(systemName: set.completed ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(set.completed ? Color.accentColor : Color.secondary)
                            }
                            Stepper(value: $set.weightKg, in: 0...500, step: 2.5) {
                                Text("\(set.weightKg, specifier: "%.1f") kg")
                            }
                            Stepper(value: $set.reps, in: 0...100) {
                                Text("\(set.reps) reps")
                            }
                        }
                        .onChange(of: set.weightKg) { _, _ in persist() }
                        .onChange(of: set.reps) { _, _ in persist() }
                    }
                    Button("Add Set") {
                        entry.sets.append(entry.sets.last.map { WorkoutSet(weightKg: $0.weightKg, reps: $0.reps) } ?? WorkoutSet())
                        persist()
                    }
                }
            }
            Section {
                Button { showingPicker = true } label: {
                    Label("Add Exercise", systemImage: "plus")
                }
                if workout.finishedAt == nil {
                    Button("Finish Workout") {
                        workout.finishedAt = Date(); persist()
                        Task {
                            _ = await HealthKitManager.shared.saveStrengthWorkout(
                                start: workout.date, end: workout.finishedAt ?? Date())
                        }
                    }
                    .font(.headline)
                } else {
                    Text("Finished · Volume \(workout.totalVolumeKg, specifier: "%.0f") kg")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(workout.title)
        .sheet(isPresented: $showingPicker) {
            ExerciseListView { exercise in
                workout.entries.append(WorkoutEntry(exerciseSlug: exercise.slug, exerciseName: exercise.name))
                persist()
                showingPicker = false
            }
        }
    }

    private func persist() { workoutStore.update(workout) }
}
