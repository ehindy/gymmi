import Foundation
#if os(watchOS) && canImport(HealthKit)
import HealthKit
import WatchKit
#endif

/// Manages live Apple Watch workout sessions (HKWorkoutSession + HKLiveWorkoutBuilder)
/// so heart rate, active calories, and background motion tracking stay alive.
@MainActor
public final class WatchWorkoutSessionManager: NSObject, ObservableObject {
    @Published public var isRunning: Bool = false
    @Published public var heartRate: Double = 0
    @Published public var activeCalories: Double = 0
    @Published public var startDate: Date?

    #if os(watchOS) && canImport(HealthKit)
    private let healthStore = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?
    #endif

    public func requestAuthorization() async {
        #if os(watchOS) && canImport(HealthKit)
        guard HKHealthStore.isHealthDataAvailable() else { return }
        let share: Set<HKSampleType> = [
            HKObjectType.workoutType(),
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!
        ]
        let read: Set<HKObjectType> = [
            HKObjectType.workoutType(),
            HKObjectType.quantityType(forIdentifier: .heartRate)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!
        ]
        try? await healthStore.requestAuthorization(toShare: share, read: read)
        #endif
    }

    public func startSession() async {
        await requestAuthorization()
        startDate = .now
        heartRate = 0
        activeCalories = 0
        isRunning = true

        #if os(watchOS) && canImport(HealthKit)
        let config = HKWorkoutConfiguration()
        config.activityType = .traditionalStrengthTraining
        config.locationType = .indoor

        do {
            let newSession = try HKWorkoutSession(healthStore: healthStore, configuration: config)
            let newBuilder = newSession.associatedWorkoutBuilder()
            newBuilder.dataSource = HKLiveWorkoutDataSource(healthStore: healthStore, workoutConfiguration: config)
            newSession.delegate = self
            newBuilder.delegate = self

            session = newSession
            builder = newBuilder

            let start = Date()
            startDate = start
            newSession.startActivity(with: start)
            try await newBuilder.beginCollection(at: start)
        } catch {
            isRunning = false
        }
        #endif
    }

    public func endSession() async {
        isRunning = false
        #if os(watchOS) && canImport(HealthKit)
        let end = Date()
        session?.end()
        if let builder {
            try? await builder.endCollection(at: end)
            _ = try? await builder.finishWorkout()
        }
        session = nil
        builder = nil
        #endif
    }

    public func playHapticTap() {
        #if os(watchOS)
        WKInterfaceDevice.current().play(.click)
        #endif
    }

    public func playHapticSuccess() {
        #if os(watchOS)
        WKInterfaceDevice.current().play(.success)
        #endif
    }
}

#if os(watchOS) && canImport(HealthKit)
extension WatchWorkoutSessionManager: HKWorkoutSessionDelegate, HKLiveWorkoutBuilderDelegate {
    nonisolated public func workoutSession(
        _ workoutSession: HKWorkoutSession,
        didChangeTo toState: HKWorkoutSessionState,
        from fromState: HKWorkoutSessionState,
        date: Date
    ) {}

    nonisolated public func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {}

    nonisolated public func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}

    nonisolated public func workoutBuilder(
        _ workoutBuilder: HKLiveWorkoutBuilder,
        didCollectDataOf collectedTypes: Set<HKSampleType>
    ) {
        for type in collectedTypes {
            guard let quantityType = type as? HKQuantityType else { continue }
            let statistics = workoutBuilder.statistics(for: quantityType)
            Task { @MainActor in
                switch quantityType {
                case HKQuantityType.quantityType(forIdentifier: .heartRate):
                    let unit = HKUnit.count().unitDivided(by: .minute())
                    self.heartRate = statistics?.mostRecentQuantity()?.doubleValue(for: unit) ?? self.heartRate
                case HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned):
                    self.activeCalories = statistics?.sumQuantity()?.doubleValue(for: .kilocalorie()) ?? self.activeCalories
                default:
                    break
                }
            }
        }
    }
}
#endif
