import Foundation
import WatchConnectivity

/// Watch side of WatchConnectivity: receives plan/exercise selection from
/// iPhone, streams live metrics and set completions back.
final class WatchConnectivityManager: NSObject, ObservableObject, WCSessionDelegate {
    static let shared = WatchConnectivityManager()

    @Published private(set) var plan: [WatchExercise] = WatchExercise.starters
    @Published private(set) var selectedExercise: WatchExercise?
    @Published private(set) var isPhoneReachable = false

    private override init() { super.init() }

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func send(_ message: WorkoutMessage) {
        let session = WCSession.default
        guard session.activationState == .activated else { return }
        let payload = message.encodedDictionary()
        guard !payload.isEmpty else { return }
        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil, errorHandler: nil)
        } else {
            // Queued delivery for important events when phone is away.
            session.transferUserInfo(payload)
        }
    }

    // MARK: WCSessionDelegate
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        DispatchQueue.main.async { self.isPhoneReachable = session.isReachable }
    }

    func sessionReachabilityDidChange(_ session: WCSession) {
        DispatchQueue.main.async { self.isPhoneReachable = session.isReachable }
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
            case .plan(let exercises):
                if !exercises.isEmpty { self.plan = exercises }
            case .selectExercise(let exercise):
                self.selectedExercise = exercise
            case .metrics, .setCompleted, .workoutEnded:
                break // watch -> phone only
            }
        }
    }
}
