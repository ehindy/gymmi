import Foundation
#if canImport(AppIntents)
import AppIntents

/// Starts a strength workout session via Siri / Shortcuts ("Start a workout with Gymmi").
struct StartGymmiWorkoutIntent: AppIntent {
    static var title: LocalizedStringResource = "Start a Workout"
    static var description = IntentDescription("Starts a new strength workout session in Gymmi.")
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult & ProvidesDialog {
        NotificationCenter.default.post(name: .gymmiStartWorkoutShortcut, object: nil)
        return .result(dialog: "Starting your Gymmi workout.")
    }
}

/// Logs the next set via Siri / Shortcuts ("Log my next set on Gymmi").
struct LogNextGymmiSetIntent: AppIntent {
    static var title: LocalizedStringResource = "Log My Next Set"
    static var description = IntentDescription("Logs the next working set in your active Gymmi workout.")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        NotificationCenter.default.post(name: .gymmiLogNextSetShortcut, object: nil)
        return .result(dialog: "Logged your set in Gymmi.")
    }
}

/// Ends the active workout session via Siri / Shortcuts ("End my workout on Gymmi").
struct EndGymmiWorkoutIntent: AppIntent {
    static var title: LocalizedStringResource = "End My Workout"
    static var description = IntentDescription("Finishes and saves your active Gymmi workout.")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        NotificationCenter.default.post(name: .gymmiEndWorkoutShortcut, object: nil)
        return .result(dialog: "Your Gymmi workout has been saved.")
    }
}

/// Exposes the 3 core voice shortcuts in the iOS Shortcuts app and Siri.
struct GymmiAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartGymmiWorkoutIntent(),
            phrases: [
                "Start a workout with \(.applicationName)",
                "Begin my workout on \(.applicationName)"
            ],
            shortTitle: "Start Workout",
            systemImageName: "play.fill"
        )
        AppShortcut(
            intent: LogNextGymmiSetIntent(),
            phrases: [
                "Log my next set on \(.applicationName)",
                "Log a set in \(.applicationName)"
            ],
            shortTitle: "Log Next Set",
            systemImageName: "checkmark.circle.fill"
        )
        AppShortcut(
            intent: EndGymmiWorkoutIntent(),
            phrases: [
                "End my workout on \(.applicationName)",
                "Finish my workout in \(.applicationName)"
            ],
            shortTitle: "End Workout",
            systemImageName: "stop.fill"
        )
    }
}
#endif

public extension Notification.Name {
    static let gymmiStartWorkoutShortcut = Notification.Name("com.ehindy.gymmi.shortcut.start")
    static let gymmiLogNextSetShortcut = Notification.Name("com.ehindy.gymmi.shortcut.logSet")
    static let gymmiEndWorkoutShortcut = Notification.Name("com.ehindy.gymmi.shortcut.end")
}
