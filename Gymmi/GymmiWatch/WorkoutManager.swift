import Foundation
import HealthKit
import WatchKit

/// Owns the live workout on the watch:
/// HKWorkoutSession + HKLiveWorkoutBuilder (heart rate, active energy),
/// motion sensors feeding the rep-counting engine, haptics, and
/// WatchConnectivity metric streaming to the iPhone.
final class WorkoutManager: NSObject, ObservableObject {
    // Published live state for the UI
    @Published private(set) var isRunning = false
    @Published private(set) var isPaused = false
    @Published private(set) var heartRateBPM: Double = 0
    @Published private(set) var activeEnergyKcal: Double = 0
    @Published private(set) var elapsedSeconds: Double = 0
    @Published private(set) var currentReps = 0
    @Published private(set) var completedSets = 0
    @Published private(set) var currentExercise: WatchExercise?
    @Published private(set) var detectedPattern: MovementPattern = .unknown
    @Published private(set) var detectedEstimate: MovementEstimate?
    @Published var authorizationError: String?
    /// Which motion engine is live, shown on the watch for verification.
    var engineStatus: String {
        repEngine.isModelLoaded && detector.isModelLoaded
            ? "CoreML engine"
            : "Signal fallback (model failed to load)"
    }

    let motionManager = MotionManager()
    private let repEngine = CoreMLRepCounter() // CoreML engine; signal fallback only if load fails
    private let detector = ExerciseDetector()

    private let healthStore = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?
    private var startDate: Date?
    private var pausedAt: Date?
    private var accumulatedPausedSeconds: TimeInterval = 0
    private var metricsTimer: Timer?
    private var sampleCounter = 0

    override init() {
        super.init()
        repEngine.onRep = { [weak self] in
            DispatchQueue.main.async {
                guard let self, self.isRunning, !self.isPaused else { return }
                self.currentReps += 1
                WKInterfaceDevice.current().play(.click)
                self.streamMetrics()
            }
        }
        motionManager.onSample = { [weak self] sample in
            guard let self else { return }
            self.repEngine.process(sample)
            self.sampleCounter += 1
            if self.sampleCounter % 50 == 0 { // classify every 1 s, 2 s sliding window
                let estimate = self.detector.estimate(samples: self.motionManager.recentSamples(100))
                if let topClass = estimate.topClassIndex {
                    // Feed detected class to the rep model as exInput.
                    // Both models share one 196-class label space
                    // (audit A), so the index transfers directly; the
                    // ordered name mapping itself is unrecovered.
                    self.repEngine.exerciseLabelIndex = topClass
                }
                DispatchQueue.main.async {
                    self.detectedPattern = estimate.pattern
                    self.detectedEstimate = estimate
                }
            }
        }
    }

    // MARK: Authorization
    func requestAuthorization() {
        let share: Set<HKSampleType> = [HKObjectType.workoutType()]
        let read: Set<HKObjectType> = [
            HKObjectType.quantityType(forIdentifier: .heartRate)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning)!
        ]
        healthStore.requestAuthorization(toShare: share, read: read) { [weak self] success, error in
            DispatchQueue.main.async {
                if !success {
                    self?.authorizationError = error?.localizedDescription ?? "Health access denied"
                }
            }
        }
    }

    // MARK: Lifecycle
    func start(exercise: WatchExercise?) {
        requestAuthorization()
        currentExercise = exercise
        currentReps = 0
        completedSets = 0
        heartRateBPM = 0
        activeEnergyKcal = 0
        elapsedSeconds = 0
        pausedAt = nil
        accumulatedPausedSeconds = 0
        repEngine.reset()
        motionManager.resetBuffer()

        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .traditionalStrengthTraining
        configuration.locationType = .indoor

        do {
            let session = try HKWorkoutSession(healthStore: healthStore, configuration: configuration)
            let builder = session.associatedWorkoutBuilder()
            builder.dataSource = HKLiveWorkoutDataSource(
                healthStore: healthStore, workoutConfiguration: configuration)
            session.delegate = self
            builder.delegate = self
            self.session = session
            self.builder = builder

            startDate = Date()
            session.startActivity(with: startDate)
            builder.beginCollection(withStart: startDate!) { [weak self] _, error in
                if let error {
                    DispatchQueue.main.async { self?.authorizationError = error.localizedDescription }
                }
            }
        } catch {
            authorizationError = error.localizedDescription
            return
        }

        motionManager.start()
        isRunning = true
        isPaused = false
        startMetricsTimer()
        WKInterfaceDevice.current().play(.start)
    }

    func pause() {
        guard !isPaused else { return }
        session?.pause()
        pausedAt = Date()
        isPaused = true
    }

    func resume() {
        guard isPaused else { return }
        if let pausedAt {
            accumulatedPausedSeconds += Date().timeIntervalSince(pausedAt)
            self.pausedAt = nil
        }
        session?.resume()
        isPaused = false
    }

    /// Finish current set: report to iPhone, haptic, reset rep counter.
    func completeSet() {
        completedSets += 1
        if let exercise = currentExercise {
            WatchConnectivityManager.shared.send(
                .setCompleted(exerciseSlug: exercise.slug, reps: currentReps, setIndex: completedSets))
        }
        currentReps = 0
        repEngine.reset()
        WKInterfaceDevice.current().play(.success)
        streamMetrics()
    }

    func selectExercise(_ exercise: WatchExercise) {
        currentExercise = exercise
        currentReps = 0
        repEngine.reset()
        streamMetrics()
    }

    func end() {
        let duration = elapsedSeconds
        let sets = completedSets
        motionManager.stop()
        metricsTimer?.invalidate()
        metricsTimer = nil
        session?.end()
        builder?.endCollection(withEnd: Date()) { [weak self] _, _ in
            self?.builder?.finishWorkout { _, _ in }
        }
        isRunning = false
        isPaused = false
        WatchConnectivityManager.shared.send(
            .workoutEnded(totalSets: sets, durationSeconds: duration))
        WKInterfaceDevice.current().play(.stop)
    }

    // MARK: Metrics streaming
    private func startMetricsTimer() {
        metricsTimer?.invalidate()
        metricsTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self, self.isRunning, !self.isPaused, let start = self.startDate else { return }
            self.elapsedSeconds = max(0, Date().timeIntervalSince(start) - self.accumulatedPausedSeconds)
            self.streamMetrics()
        }
    }

    private func streamMetrics() {
        WatchConnectivityManager.shared.send(.metrics(WatchLiveMetrics(
            heartRateBPM: heartRateBPM,
            activeEnergyKcal: activeEnergyKcal,
            elapsedSeconds: elapsedSeconds,
            currentExerciseSlug: currentExercise?.slug,
            currentReps: currentReps,
            completedSets: completedSets,
            isPaused: isPaused,
            timestamp: Date()
        )))
    }
}

// MARK: HKWorkoutSessionDelegate
extension WorkoutManager: HKWorkoutSessionDelegate {
    func workoutSession(_ workoutSession: HKWorkoutSession,
                        didChangeTo toState: HKWorkoutSessionState,
                        from fromState: HKWorkoutSessionState,
                        date: Date) {
        DispatchQueue.main.async {
            self.isPaused = (toState == .paused)
            if toState == .ended { self.isRunning = false }
        }
    }

    func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {
        DispatchQueue.main.async { self.authorizationError = error.localizedDescription }
    }
}

// MARK: HKLiveWorkoutBuilderDelegate
extension WorkoutManager: HKLiveWorkoutBuilderDelegate {
    func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}

    func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder,
                        didCollectDataOf collectedTypes: Set<HKSampleType>) {
        for type in collectedTypes {
            guard let quantityType = type as? HKQuantityType,
                  let statistics = workoutBuilder.statistics(for: quantityType) else { continue }
            DispatchQueue.main.async {
                switch quantityType {
                case HKObjectType.quantityType(forIdentifier: .heartRate):
                    let unit = HKUnit.count().unitDivided(by: .minute())
                    self.heartRateBPM = statistics.mostRecentQuantity()?.doubleValue(for: unit) ?? self.heartRateBPM
                case HKObjectType.quantityType(forIdentifier: .activeEnergyBurned):
                    self.activeEnergyKcal = statistics.sumQuantity()?.doubleValue(for: .kilocalorie()) ?? self.activeEnergyKcal
                default:
                    break
                }
            }
        }
    }
}
