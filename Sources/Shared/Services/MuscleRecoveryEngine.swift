import Foundation

/// Computes muscle recovery percentages from recent workout history.
public enum MuscleRecoveryEngine {
    public static func compute(
        workouts: [WorkoutSession],
        exercises: [ExerciseDefinition],
        now: Date = .now
    ) -> [MuscleRecoveryStatus] {
        let sevenDaysAgo = now.addingTimeInterval(-7 * 24 * 3600)
        var lastTrained: [MuscleGroup: Date] = [:]
        var weeklySets: [MuscleGroup: Int] = [:]
        var muscleFatigueLoad: [MuscleGroup: Double] = [:]

        let exerciseMap = Dictionary(uniqueKeysWithValues: exercises.map { ($0.id, $0) })

        for workout in workouts where workout.startedAt >= sevenDaysAgo {
            for set in workout.sets where !set.isWarmup {
                guard let def = exerciseMap[set.exerciseId] else { continue }
                let setDate = set.completedAt

                // Primary muscle receives full stimulus; secondary receives 0.5x.
                register(
                    muscle: def.primaryMuscle,
                    date: setDate,
                    weight: 1.0,
                    now: now,
                    lastTrained: &lastTrained,
                    weeklySets: &weeklySets,
                    fatigueLoad: &muscleFatigueLoad
                )
                for secondary in def.secondaryMuscles {
                    register(
                        muscle: secondary,
                        date: setDate,
                        weight: 0.5,
                        now: now,
                        lastTrained: &lastTrained,
                        weeklySets: &weeklySets,
                        fatigueLoad: &muscleFatigueLoad
                    )
                }
            }
        }

        return MuscleGroup.allCases.map { muscle in
            let load = muscleFatigueLoad[muscle] ?? 0
            let recovery = max(0.0, min(1.0, 1.0 - load))
            return MuscleRecoveryStatus(
                muscle: muscle,
                recoveryFraction: recovery,
                lastTrainedAt: lastTrained[muscle],
                weeklySets: weeklySets[muscle] ?? 0
            )
        }
    }

    private static func register(
        muscle: MuscleGroup,
        date: Date,
        weight: Double,
        now: Date,
        lastTrained: inout [MuscleGroup: Date],
        weeklySets: inout [MuscleGroup: Int],
        fatigueLoad: inout [MuscleGroup: Double]
    ) {
        if let existing = lastTrained[muscle] {
            if date > existing { lastTrained[muscle] = date }
        } else {
            lastTrained[muscle] = date
        }

        if weight >= 1.0 {
            weeklySets[muscle, default: 0] += 1
        }

        let elapsedHours = max(0, now.timeIntervalSince(date) / 3600.0)
        let decay = max(0, 1.0 - (elapsedHours / muscle.recoveryHours))
        // Each working set adds ~12% fatigue load that decays linearly over the recovery window.
        let addedFatigue = 0.12 * weight * decay
        fatigueLoad[muscle, default: 0] += addedFatigue
    }
}
