import Foundation
import WatchConnectivity

/// iPhone side of WatchConnectivity: sends plan/exercise selection to the
/// watch, receives live metrics (heart rate, reps, sets) during a workout.
final class PhoneConnectivityManager: NSObject, ObservableObject, WCSessionDelegate {
    static let shared = PhoneConnectivityManager()

    @Published private(set) var isWatchReachable = false
    @Published private(set) var latestMetrics: WatchLiveMetrics?
    @Published private(set) var lastCompletedSet: (exerciseSlug: String, reps: Int, setIndex: Int)?

    private override init() { super.init() }

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func sendPlan(_ exercises: [WatchExercise]) {
        send(.plan(exercises))
    }

    func sendSelectedExercise(_ exercise: WatchExercise) {
        send(.selectExercise(exercise))
    }

    private func send(_ message: WorkoutMessage) {
        let session = WCSession.default
        guard session.activationState == .activated else { return }
        let payload = message.encodedDictionary()
        guard !payload.isEmpty else { return }
        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil, errorHandler: nil)
        } else {
            session.transferUserInfo(payload)
        }
    }

    // MARK: WCSessionDelegate
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        DispatchQueue.main.async { self.isWatchReachable = session.isReachable }
    }

    func sessionReachabilityDidChange(_ session: WCSession) {
        DispatchQueue.main.async { self.isWatchReachable = session.isReachable }
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) {
        // Re-activate for the newly paired watch.
        WCSession.default.activate()
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        handle(message)
    }

    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        handle(userInfo)
    }

    private func handle(_ dictionary: [String: Any]) {
        guard let message = WorkoutMessage.decode(from: dictionary) else { return }
        DispatchQueue.main.async {
            switch message {
            case .metrics(let metrics):
                self.latestMetrics = metrics
            case .setCompleted(let slug, let reps, let setIndex):
                self.lastCompletedSet = (slug, reps, setIndex)
            case .workoutEnded:
                self.latestMetrics = nil
            case .plan, .selectExercise:
                break // phone -> watch only
            }
        }
    }
}
