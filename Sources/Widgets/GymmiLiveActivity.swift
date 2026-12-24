import SwiftUI
#if canImport(ActivityKit)
import ActivityKit
#endif
#if canImport(WidgetKit)
import WidgetKit
#endif

#if canImport(ActivityKit)
/// Shared attributes for the Lock Screen & Dynamic Island Live Activity during an active workout.
public struct GymmiWorkoutActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var exerciseName: String
        public var setNumber: Int
        public var totalSets: Int
        public var totalVolumeKg: Double
        public var restSecondsRemaining: Int
        public var isResting: Bool

        public init(
            exerciseName: String,
            setNumber: Int,
            totalSets: Int,
            totalVolumeKg: Double,
            restSecondsRemaining: Int,
            isResting: Bool
        ) {
            self.exerciseName = exerciseName
            self.setNumber = setNumber
            self.totalSets = totalSets
            self.totalVolumeKg = totalVolumeKg
            self.restSecondsRemaining = restSecondsRemaining
            self.isResting = isResting
        }
    }

    public var workoutTitle: String
    public var startedAt: Date

    public init(workoutTitle: String, startedAt: Date) {
        self.workoutTitle = workoutTitle
        self.startedAt = startedAt
    }
}
#endif

#if canImport(WidgetKit) && canImport(ActivityKit) && os(iOS)
/// Live Activity widget configuration for Lock Screen and Dynamic Island.
/// Add this file to a `WidgetExtension` target in Xcode when you want to activate Live Activities.
struct GymmiWorkoutLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: GymmiWorkoutActivityAttributes.self) { context in
            // Lock Screen Banner
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(context.attributes.workoutTitle)
                        .font(.caption.bold())
                        .foregroundStyle(GymmiTheme.accent)
                    Text(context.state.exerciseName)
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text("Set \(context.state.setNumber) • \(Int(context.state.totalVolumeKg)) kg")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.white.opacity(0.7))
                }
                Spacer()
                if context.state.isResting && context.state.restSecondsRemaining > 0 {
                    VStack(spacing: 2) {
                        Text("REST")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(GymmiTheme.bronze)
                        Text(GymmiTheme.formatDuration(TimeInterval(context.state.restSecondsRemaining)))
                            .font(.title2.monospacedDigit().bold())
                            .foregroundStyle(GymmiTheme.accent)
                    }
                } else {
                    Text(context.attributes.startedAt, style: .timer)
                        .font(.title3.monospacedDigit().bold())
                        .foregroundStyle(.white)
                }
            }
            .padding()
            .activityBackgroundTint(GymmiTheme.background)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading) {
                        Text(context.state.exerciseName)
                            .font(.caption.bold())
                            .lineLimit(1)
                        Text("\(context.state.totalSets) sets")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if context.state.isResting && context.state.restSecondsRemaining > 0 {
                        Text(GymmiTheme.formatDuration(TimeInterval(context.state.restSecondsRemaining)))
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(GymmiTheme.accent)
                    } else {
                        Text(context.attributes.startedAt, style: .timer)
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(GymmiTheme.accent)
                    }
                }
            } compactLeading: {
                Image(systemName: "dumbbell.fill")
                    .foregroundStyle(GymmiTheme.accent)
            } compactTrailing: {
                if context.state.isResting && context.state.restSecondsRemaining > 0 {
                    Text("\(context.state.restSecondsRemaining)s")
                        .font(.caption2.monospacedDigit().bold())
                        .foregroundStyle(GymmiTheme.accent)
                } else {
                    Text("\(context.state.totalSets)")
                        .font(.caption2.monospacedDigit().bold())
                }
            } minimal: {
                Image(systemName: "dumbbell.fill")
                    .foregroundStyle(GymmiTheme.accent)
            }
        }
    }
}
#endif
