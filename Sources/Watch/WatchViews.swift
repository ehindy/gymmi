import SwiftUI
import Combine

struct WatchRootView: View {
    @EnvironmentObject private var store: WorkoutStore
    @EnvironmentObject private var watchSession: WatchWorkoutSessionManager
    @EnvironmentObject private var repEngine: RepCounterEngine

    @State private var selectedExercise: ExerciseDefinition = ExerciseCatalog.defaultExercises[0]
    @State private var weightKg: Double = 20
    @State private var restRemaining: Int = 0
    @State private var showExerciseList = false

    var body: some View {
        if watchSession.isRunning {
            WatchActiveWorkoutView(
                selectedExercise: $selectedExercise,
                weightKg: $weightKg,
                restRemaining: $restRemaining,
                showExerciseList: $showExerciseList
            )
        } else {
            WatchStartView(selectedExercise: $selectedExercise, weightKg: $weightKg)
        }
    }
}

struct WatchStartView: View {
    @EnvironmentObject private var store: WorkoutStore
    @EnvironmentObject private var watchSession: WatchWorkoutSessionManager
    @EnvironmentObject private var repEngine: RepCounterEngine

    @Binding var selectedExercise: ExerciseDefinition
    @Binding var weightKg: Double

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 10) {
                    Button {
                        startWorkout(title: "Strength")
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: "play.fill")
                                .font(.title3)
                            Text("Start")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(GymmiTheme.accent)
                        .foregroundStyle(.black)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    ForEach(store.templates.prefix(3)) { template in
                        Button {
                            startWorkout(title: template.name)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(template.name)
                                        .font(.caption.bold())
                                    Text("\(template.exercises.count) exercises")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundStyle(GymmiTheme.accent)
                            }
                            .padding(10)
                            .background(GymmiTheme.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 4)
            }
            .navigationTitle("Gymmi")
        }
    }

    private func startWorkout(title: String) {
        store.startWorkout(title: title)
        weightKg = store.lastWeight(for: selectedExercise.id)
        repEngine.onRepDetected = { _ in
            watchSession.playHapticTap()
        }
        repEngine.start(for: selectedExercise, recordDataset: true)
        Task {
            await watchSession.startSession()
        }
    }
}

struct WatchActiveWorkoutView: View {
    @EnvironmentObject private var store: WorkoutStore
    @EnvironmentObject private var watchSession: WatchWorkoutSessionManager
    @EnvironmentObject private var repEngine: RepCounterEngine
    @EnvironmentObject private var syncService: WorkoutSyncService

    @Binding var selectedExercise: ExerciseDefinition
    @Binding var weightKg: Double
    @Binding var restRemaining: Int
    @Binding var showExerciseList: Bool

    @State private var now: Date = .now
    @State private var crownReps: Double = 0
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        TabView {
            // Page 1: Live Auto-Tracking Set Screen
            VStack(spacing: 6) {
                HStack {
                    Label("\(Int(watchSession.heartRate))", systemImage: "heart.fill")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(GymmiTheme.danger)
                    Spacer()
                    Text(GymmiTheme.formatDuration(now.timeIntervalSince(watchSession.startDate ?? now)))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(GymmiTheme.accent)
                }

                Button {
                    showExerciseList = true
                } label: {
                    Text(selectedExercise.name)
                        .font(.caption.bold())
                        .lineLimit(1)
                        .foregroundStyle(GymmiTheme.accentBlue)
                }
                .buttonStyle(.plain)

                if restRemaining > 0 {
                    RestTimerRing(remaining: restRemaining, total: store.defaultRestSeconds, lineWidth: 5)
                        .frame(width: 72, height: 72)
                    Button("Skip Rest") { restRemaining = 0 }
                        .font(.caption2)
                } else {
                    Text("\(repEngine.currentReps)")
                        .font(.system(size: 46, weight: .black, design: .rounded).monospacedDigit())
                        .foregroundStyle(GymmiTheme.accent)
                        .focusable()
                        .digitalCrownRotation($crownReps, from: 0, through: 100, by: 1, sensitivity: .low)
                        .onChange(of: crownReps) { _, newValue in
                            let delta = Int(newValue) - repEngine.currentReps
                            if delta != 0 {
                                repEngine.adjustReps(by: delta)
                            }
                        }

                    HStack(spacing: 8) {
                        Button("-") { weightKg = max(0, weightKg - 2.5) }
                            .font(.caption2.bold())
                        Text(store.weightUnit.format(weightKg))
                            .font(.caption2.monospacedDigit().bold())
                        Button("+") { weightKg += 2.5 }
                            .font(.caption2.bold())
                    }

                    Button {
                        logCurrentSet()
                    } label: {
                        Text("Log Set")
                            .font(.caption.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(GymmiTheme.accent)
                            .foregroundStyle(.black)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 4)

            // Page 2: Controls & Finish
            VStack(spacing: 10) {
                Text("\(store.activeWorkout?.workingSetCount ?? 0) sets logged")
                    .font(.caption.bold())
                Text(store.weightUnit.format(store.activeWorkout?.totalVolumeKg ?? 0))
                    .font(.title3.monospacedDigit().bold())
                    .foregroundStyle(GymmiTheme.accent)

                Button("Switch Exercise") {
                    showExerciseList = true
                }
                .font(.caption)

                Button(role: .destructive) {
                    finishWorkout()
                } label: {
                    Text("Finish Workout")
                        .font(.caption.bold())
                        .frame(maxWidth: .infinity)
                }
            }
            .padding()
        }
        .tabViewStyle(.page)
        .sheet(isPresented: $showExerciseList) {
            List(store.allExercises) { exercise in
                Button(exercise.name) {
                    selectedExercise = exercise
                    weightKg = store.lastWeight(for: exercise.id)
                    repEngine.configure(for: exercise)
                    repEngine.resetReps()
                    crownReps = 0
                    showExerciseList = false
                }
                .font(.caption)
            }
        }
        .onReceive(ticker) { tick in
            now = tick
            if restRemaining > 0 {
                restRemaining -= 1
                RestCuePlayer.shared.handleRestTick(remaining: restRemaining, preferHebrew: store.preferHebrew)
            }
            crownReps = Double(repEngine.currentReps)
        }
    }

    private func logCurrentSet() {
        let reps = max(1, repEngine.currentReps)
        store.addSet(
            exercise: selectedExercise,
            reps: reps,
            weightKg: weightKg,
            isAutoDetected: true
        )
        watchSession.playHapticSuccess()
        repEngine.resetReps()
        crownReps = 0
        restRemaining = store.defaultRestSeconds
    }

    private func finishWorkout() {
        let recorded = repEngine.stop()
        _ = RepCounterEngine.exportDatasetCSV(samples: recorded)
        let hr = watchSession.heartRate > 0 ? watchSession.heartRate : nil
        let cal = watchSession.activeCalories > 0 ? watchSession.activeCalories : nil
        let finished = store.activeWorkout
        store.finishActiveWorkout(averageHeartRate: hr, activeCalories: cal)
        if var completed = finished, !completed.sets.isEmpty {
            completed.endedAt = .now
            completed.averageHeartRate = hr
            completed.activeCalories = cal
            syncService.sendWorkout(completed)
        }
        Task {
            await watchSession.endSession()
        }
    }
}
