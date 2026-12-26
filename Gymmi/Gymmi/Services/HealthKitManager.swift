import Foundation
import HealthKit

/// חיבור Apple Health: בקשת הרשאות ושמירת אימון.
/// דורש Capability של HealthKit (כבר מוגדר ב־Gymmi.entitlements) ומכשיר אמיתי לבדיקה מלאה.
final class HealthKitManager {
    static let shared = HealthKitManager()
    private let store = HKHealthStore()

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    func requestAuthorization() async -> Bool {
        guard isAvailable else { return false }
        let share: Set<HKSampleType> = [HKObjectType.workoutType()]
        var read: Set<HKObjectType> = [HKObjectType.workoutType()]
        if let heartRate = HKObjectType.quantityType(forIdentifier: .heartRate) { read.insert(heartRate) }
        if let energy = HKObjectType.quantityType(forIdentifier: .activeEnergyBurned) { read.insert(energy) }
        do {
            try await store.requestAuthorization(toShare: share, read: read)
            return store.authorizationStatus(for: HKObjectType.workoutType()) == .sharingAuthorized
        } catch {
            return false
        }
    }

    func saveWorkout(kind: WorkoutKind = .strength, start: Date, end: Date) async -> Bool {
        guard isAvailable else { return false }
        let activityType: HKWorkoutActivityType = kind == .cardio ? .mixedCardio : .traditionalStrengthTraining
        let workout = HKWorkout(activityType: activityType, start: start, end: end)
        do {
            try await store.save(workout)
            return true
        } catch {
            return false
        }
    }

    func saveStrengthWorkout(start: Date, end: Date) async -> Bool {
        await saveWorkout(kind: .strength, start: start, end: end)
    }
}
