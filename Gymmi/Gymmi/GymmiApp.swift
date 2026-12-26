import SwiftUI

@main
struct GymmiApp: App {
    @StateObject private var exerciseStore: ExerciseStore
    @StateObject private var workoutStore: WorkoutStore
    @StateObject private var phoneConnectivity = PhoneConnectivityManager.shared

    init() {
        let exercises = ExerciseStore()
        let workouts = WorkoutStore()
        _exerciseStore = StateObject(wrappedValue: exercises)
        _workoutStore = StateObject(wrappedValue: workouts)

        // Siri/Shortcuts: observe on the main queue so intents act on the
        // real store safely without risking a background MainActor assertion.
        NotificationCenter.default.addObserver(
            forName: .gymmiShortcut, object: nil, queue: .main
        ) { notification in
            guard let raw = notification.userInfo?["action"] as? String,
                  let action = GymmiShortcutAction(rawValue: raw) else { return }
            MainActor.assumeIsolated {
                let result: String
                switch action {
                case .start: result = workouts.startWorkoutFromShortcut()
                case .logNextSet: result = workouts.logNextSetFromShortcut()
                case .end: result = workouts.endActiveWorkoutFromShortcut()
                }
                UserDefaults.standard.set(
                    result, forKey: GymmiShortcutAction.resultDefaultsKey)
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(exerciseStore)
                .environmentObject(workoutStore)
                .environmentObject(phoneConnectivity)
                .onAppear {
                    phoneConnectivity.onMetrics = { [workoutStore] metrics in
                        workoutStore.applyWatchMetrics(metrics)
                    }
                    phoneConnectivity.onSetCompleted = { [workoutStore] slug, reps, setIndex in
                        workoutStore.applyWatchSetCompleted(exerciseSlug: slug, reps: reps, setIndex: setIndex)
                    }
                    phoneConnectivity.onWorkoutEnded = { [workoutStore] totalSets, duration in
                        workoutStore.applyWatchWorkoutEnded(totalSets: totalSets, durationSeconds: duration)
                    }
                    phoneConnectivity.activate()
                }
                .preferredColorScheme(colorScheme)
        }
    }

    private var colorScheme: ColorScheme? {
        switch workoutStore.theme {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}
