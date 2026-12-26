import SwiftUI

struct WatchContentView: View {
    @EnvironmentObject private var workout: WorkoutManager
    @EnvironmentObject private var connectivity: WatchConnectivityManager
    @State private var showingExercisePicker = false

    var body: some View {
        NavigationStack {
            if workout.isRunning {
                liveWorkoutView
            } else {
                startView
            }
        }
        .sheet(isPresented: $showingExercisePicker) {
            exercisePicker
        }
        .onChange(of: connectivity.selectedExercise) { _, exercise in
            if let exercise, workout.isRunning {
                workout.selectExercise(exercise)
            }
        }
    }

    // MARK: Start screen
    private var startView: some View {
        ScrollView {
            VStack(spacing: 10) {
                Text("Gymmi").font(.title3.bold())
                if let error = workout.authorizationError {
                    Text(error).font(.caption2).foregroundStyle(.red)
                }
                Button {
                    workout.start(exercise: connectivity.plan.first)
                } label: {
                    Label("Start Workout", systemImage: "play.fill")
                }
                .buttonStyle(.borderedProminent)

                Button("Choose Exercise") { showingExercisePicker = true }

                Text(connectivity.isPhoneReachable ? "iPhone connected" : "iPhone not reachable")
                    .font(.caption2).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Gymmi")
    }

    // MARK: Live workout
    private var liveWorkoutView: some View {
        ScrollView {
            VStack(spacing: 8) {
                Text(workout.currentExercise?.name ?? "Workout")
                    .font(.headline)
                    .lineLimit(1)

                // Big rep counter — the core of the watch experience
                Text("\(workout.currentReps)")
                    .font(.system(size: 54, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(red: 0xC6 / 255, green: 0x95 / 255, blue: 0x6B / 255))
                Text("reps · set \(workout.completedSets + 1)")
                    .font(.caption).foregroundStyle(.secondary)

                HStack(spacing: 14) {
                    Label("\(Int(workout.heartRateBPM))", systemImage: "heart.fill")
                        .foregroundStyle(.red)
                    Label("\(Int(workout.activeEnergyKcal)) kcal", systemImage: "flame.fill")
                        .foregroundStyle(.orange)
                }
                .font(.caption)

                Text(timeString(workout.elapsedSeconds))
                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)

                Text(workout.engineStatus)
                    .font(.caption2).foregroundStyle(.secondary)
                if let estimate = workout.detectedEstimate {
                    VStack(spacing: 1) {
                        if estimate.isModelBased, let topClass = estimate.topClassIndex {
                            Text("Detected class #\(topClass) of 196 · \(Int(estimate.confidence * 100))%")
                                .font(.caption2).multilineTextAlignment(.center)
                            if let second = estimate.secondClassIndex,
                               let secondConf = estimate.secondClassConfidence {
                                Text("2nd: #\(second) · \(Int(secondConf * 100))%")
                                    .font(.caption2).foregroundStyle(.secondary)
                            }
                        } else {
                            Text("Estimated: \(estimate.pattern.displayName)")
                                .font(.caption2).multilineTextAlignment(.center)
                            Text("motion estimate, not ML · \(Int(estimate.confidence * 100))%")
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                }

                Button("Done Set ✓") { workout.completeSet() }
                    .buttonStyle(.borderedProminent)

                HStack {
                    Button(workout.isPaused ? "Resume" : "Pause") {
                        workout.isPaused ? workout.resume() : workout.pause()
                    }
                    Button("Exercise") { showingExercisePicker = true }
                }
                .font(.caption)

                Button("End Workout", role: .destructive) { workout.end() }
                    .font(.caption)
            }
        }
        .navigationTitle("Live")
    }

    // MARK: Exercise picker (plan from iPhone, or built-in starters)
    private var exercisePicker: some View {
        NavigationStack {
            List(connectivity.plan) { exercise in
                Button {
                    if workout.isRunning {
                        workout.selectExercise(exercise)
                    } else {
                        workout.start(exercise: exercise)
                    }
                    showingExercisePicker = false
                } label: {
                    VStack(alignment: .leading) {
                        Text(exercise.name).font(.body)
                        if let muscle = exercise.primaryMuscle {
                            Text(muscle).font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Exercise")
        }
    }

    private func timeString(_ seconds: Double) -> String {
        let total = Int(seconds)
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}
