import Foundation
#if canImport(WatchConnectivity)
import WatchConnectivity
#endif

/// Syncs completed workouts and templates between Apple Watch and iPhone using WatchConnectivity.
@MainActor
public final class WorkoutSyncService: NSObject, ObservableObject {
    @Published public var isReachable: Bool = false
    public var onWorkoutReceived: ((WorkoutSession) -> Void)?
    public var onTemplatesReceived: (([WorkoutTemplate]) -> Void)?

    public override init() {
        super.init()
        #if canImport(WatchConnectivity)
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        }
        #endif
    }

    public func sendWorkout(_ workout: WorkoutSession) {
        #if canImport(WatchConnectivity)
        guard WCSession.isSupported(), let data = try? JSONEncoder.gymmi.encode(workout) else { return }
        let payload: [String: Any] = ["type": "workout", "payload": data]
        if WCSession.default.isReachable {
            WCSession.default.sendMessage(payload, replyHandler: nil, errorHandler: nil)
        } else {
            WCSession.default.transferUserInfo(payload)
        }
        #endif
    }

    public func syncTemplates(_ templates: [WorkoutTemplate]) {
        #if canImport(WatchConnectivity)
        guard WCSession.isSupported(), let data = try? JSONEncoder.gymmi.encode(templates) else { return }
        let payload: [String: Any] = ["type": "templates", "payload": data]
        try? WCSession.default.updateApplicationContext(payload)
        #endif
    }
}

#if canImport(WatchConnectivity)
extension WorkoutSyncService: WCSessionDelegate {
    nonisolated public func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        Task { @MainActor in
            self.isReachable = session.isReachable
        }
    }

    nonisolated public func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in
            self.isReachable = session.isReachable
        }
    }

    #if os(iOS)
    nonisolated public func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated public func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
    #endif

    nonisolated public func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        handleIncoming(message)
    }

    nonisolated public func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        handleIncoming(userInfo)
    }

    nonisolated public func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        handleIncoming(applicationContext)
    }

    nonisolated private func handleIncoming(_ message: [String: Any]) {
        guard let type = message["type"] as? String,
              let data = message["payload"] as? Data else { return }
        Task { @MainActor in
            switch type {
            case "workout":
                if let workout = try? JSONDecoder.gymmi.decode(WorkoutSession.self, from: data) {
                    self.onWorkoutReceived?(workout)
                }
            case "templates":
                if let templates = try? JSONDecoder.gymmi.decode([WorkoutTemplate].self, from: data) {
                    self.onTemplatesReceived?(templates)
                }
            default:
                break
            }
        }
    }
}
#endif
