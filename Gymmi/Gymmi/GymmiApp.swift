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
                .onAppear { phoneConnectivity.activate() }
                .preferredColorScheme(.dark)
        }
    }
}
