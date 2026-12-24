import SwiftUI

@main
struct GymmiApp: App {
    @StateObject private var store = WorkoutStore()
    @StateObject private var syncService = WorkoutSyncService()
    @StateObject private var healthKit = HealthKitManager()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(store)
                .environmentObject(syncService)
                .environmentObject(healthKit)
                .preferredColorScheme(.dark)
                .environment(\.layoutDirection, store.preferHebrew ? .rightToLeft : .leftToRight)
                .tint(GymmiTheme.accent)
                .onAppear {
                    syncService.onWorkoutReceived = { workout in
                        store.mergeSyncedWorkout(workout)
                    }
                    syncService.syncTemplates(store.templates)
                }
        }
    }
}
