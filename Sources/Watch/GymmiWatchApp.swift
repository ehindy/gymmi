import SwiftUI

@main
struct GymmiWatchApp: App {
    @StateObject private var store = WorkoutStore()
    @StateObject private var syncService = WorkoutSyncService()
    @StateObject private var repEngine = RepCounterEngine()
    @StateObject private var watchSession = WatchWorkoutSessionManager()

    var body: some Scene {
        WindowGroup {
            WatchRootView()
                .environmentObject(store)
                .environmentObject(syncService)
                .environmentObject(repEngine)
                .environmentObject(watchSession)
                .tint(GymmiTheme.accent)
                .onAppear {
                    syncService.onTemplatesReceived = { templates in
                        store.templates = templates
                        store.save()
                    }
                }
        }
    }
}
