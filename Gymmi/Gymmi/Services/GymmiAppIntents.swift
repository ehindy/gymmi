import Foundation
#if canImport(AppIntents)
import AppIntents
#endif

// Siri / Shortcuts intents (same 3 phrases as the original AppShortcuts).
//
// The intents post a synchronous NotificationCenter notification; the
// app registers an observer at launch (GymmiApp) that acts on the real
// WorkoutStore and writes the outcome to UserDefaults before post()
// returns, so the spoken dialog reports what actually happened instead
// of claiming success unconditionally.

enum GymmiShortcutAction: String {
    case start
    case logNextSet
    case end

    static let resultDefaultsKey = "gymmiShortcutResult"

    @MainActor
    func perform() -> String {
        UserDefaults.standard.removeObject(forKey: Self.resultDefaultsKey)
        NotificationCenter.default.post(
            name: .gymmiShortcut, object: nil,
            userInfo: ["action": rawValue])
        if let result = UserDefaults.standard.string(forKey: Self.resultDefaultsKey) {
            return result
        }
        return "Open Gymmi to continue your workout."
    }
}

/// Starts a strength workout via Siri / Shortcuts ("Start a workout with Gymmi").
struct StartGymmiWorkoutIntent: AppIntent {
    static var title: LocalizedStringResource = "Start a Workout"
    static var description = IntentDescription("Starts a new strength workout session in Gymmi.")
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let dialog = await MainActor.run { GymmiShortcutAction.start.perform() }
        return .result(dialog: IntentDialog(stringLiteral: dialog))
    }
}

/// Logs the next set via Siri / Shortcuts ("Log my next set on Gymmi").
struct LogNextGymmiSetIntent: AppIntent {
    static var title: LocalizedStringResource = "Log My Next Set"
    static var description = IntentDescription("Logs the next working set in your active Gymmi workout.")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let dialog = await MainActor.run { GymmiShortcutAction.logNextSet.perform() }
        return .result(dialog: IntentDialog(stringLiteral: dialog))
    }
}

/// Ends the active workout via Siri / Shortcuts ("End my workout on Gymmi").
struct EndGymmiWorkoutIntent: AppIntent {
    static var title: LocalizedStringResource = "End My Workout"
    static var description = IntentDescription("Finishes and saves your active Gymmi workout.")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let dialog = await MainActor.run { GymmiShortcutAction.end.perform() }
        return .result(dialog: IntentDialog(stringLiteral: dialog))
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
public extension Notification.Name {
    static let gymmiShortcut = Notification.Name("com.ehindy.gymmi.shortcut")
    // Legacy names kept for compatibility.
    static let gymmiStartWorkoutShortcut = Notification.Name("com.ehindy.gymmi.shortcut.start")
    static let gymmiLogNextSetShortcut = Notification.Name("com.ehindy.gymmi.shortcut.logSet")
    static let gymmiEndWorkoutShortcut = Notification.Name("com.ehindy.gymmi.shortcut.end")
}
