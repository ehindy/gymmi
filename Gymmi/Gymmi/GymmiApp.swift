import SwiftUI

@main
struct GymmiApp: App {
    @StateObject private var exerciseStore = ExerciseStore()
    @StateObject private var workoutStore = WorkoutStore()
    @StateObject private var phoneConnectivity = PhoneConnectivityManager.shared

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
                .preferredColorScheme(.dark)
        }
    }
}
