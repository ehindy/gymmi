import SwiftUI

@main
struct GymmiWatchApp: App {
    @StateObject private var workoutManager = WorkoutManager()
    @StateObject private var connectivity = WatchConnectivityManager.shared

    var body: some Scene {
        WindowGroup {
            WatchContentView()
                .environmentObject(workoutManager)
                .environmentObject(connectivity)
                .onAppear { connectivity.activate() }
        }
    }
}
