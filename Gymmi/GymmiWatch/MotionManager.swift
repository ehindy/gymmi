import Foundation
import CoreMotion

/// One motion sample: 12 channels, matching the ML model input
/// layout (motionInput shape 1 x 3000 x 12). Channel order follows the
/// motion struct field order:
/// userAcceleration xyz, rotationRate xyz, attitude pitch/roll/yaw,
/// gravity xyz. (Assumption documented in README; verify on device.)
struct MotionSample {
    var timestamp: TimeInterval
    var userAcceleration: (x: Double, y: Double, z: Double)
    var gravity: (x: Double, y: Double, z: Double)
    var rotationRate: (x: Double, y: Double, z: Double)
    var attitude: (roll: Double, pitch: Double, yaw: Double)

    /// 12-channel vector in model order.
    var channels: [Double] {
        [userAcceleration.x, userAcceleration.y, userAcceleration.z,
         rotationRate.x, rotationRate.y, rotationRate.z,
         attitude.pitch, attitude.roll, attitude.yaw,
         gravity.x, gravity.y, gravity.z]
    }

    /// Acceleration magnitude (g), gravity removed — main signal for rep counting.
    var accelerationMagnitude: Double {
        sqrt(userAcceleration.x * userAcceleration.x
             + userAcceleration.y * userAcceleration.y
             + userAcceleration.z * userAcceleration.z)
    }
}

/// Streams device motion (accelerometer + gyroscope + attitude fusion)
/// from the watch sensors at 50 Hz into a ring buffer, and forwards each
/// sample to a handler (the rep-counting engine).
final class MotionManager: ObservableObject {
    static let sampleRateHz: Double = 50

    private let motionManager = CMMotionManager()
    private let queue = OperationQueue()
    private let altimeter = CMAltimeter()

    /// Ring buffer: last 60 seconds at 50 Hz = 3000 samples,
    /// exactly one full window of the RepCount model input.
    private(set) var ringBuffer: [MotionSample] = []
    private let ringCapacity = 3000
    private let lock = NSLock()

    @Published private(set) var isStreaming = false
    @Published private(set) var relativeAltitudeMeters: Double = 0

    /// Called on the motion queue for every sample.
    var onSample: ((MotionSample) -> Void)?

    private var streamingFlag = false

    func start() {
        lock.lock()
        guard motionManager.isDeviceMotionAvailable, !streamingFlag else {
            lock.unlock()
            return
        }
        streamingFlag = true
        lock.unlock()
        queue.maxConcurrentOperationCount = 1
        motionManager.deviceMotionUpdateInterval = 1.0 / Self.sampleRateHz
        // .xArbitraryZVertical: attitude relative to gravity, yaw arbitrary —
        // stable for exercise motion regardless of compass heading.
        motionManager.startDeviceMotionUpdates(using: .xArbitraryZVertical, to: queue) { [weak self] motion, _ in
            guard let self, let motion else { return }
            let sample = MotionSample(
                timestamp: motion.timestamp,
                userAcceleration: (motion.userAcceleration.x, motion.userAcceleration.y, motion.userAcceleration.z),
                gravity: (motion.gravity.x, motion.gravity.y, motion.gravity.z),
                rotationRate: (motion.rotationRate.x, motion.rotationRate.y, motion.rotationRate.z),
                attitude: (motion.attitude.roll, motion.attitude.pitch, motion.attitude.yaw)
            )
            self.lock.lock()
            self.ringBuffer.append(sample)
            if self.ringBuffer.count > self.ringCapacity {
                self.ringBuffer.removeFirst(self.ringBuffer.count - self.ringCapacity)
            }
            self.lock.unlock()
            self.onSample?(sample)
        }
        if CMAltimeter.isRelativeAltitudeAvailable() {
            altimeter.startRelativeAltitudeUpdates(to: queue) { [weak self] data, _ in
                guard let data else { return }
                DispatchQueue.main.async {
                    self?.relativeAltitudeMeters = data.relativeAltitude.doubleValue
                }
            }
        }
        DispatchQueue.main.async { self.isStreaming = true }
    }

    func stop() {
        lock.lock()
        streamingFlag = false
        lock.unlock()
        motionManager.stopDeviceMotionUpdates()
        altimeter.stopRelativeAltitudeUpdates()
        DispatchQueue.main.async { self.isStreaming = false }
    }

    /// Snapshot of the most recent `count` samples (for ML windows).
    func recentSamples(_ count: Int) -> [MotionSample] {
        lock.lock(); defer { lock.unlock() }
        return Array(ringBuffer.suffix(count))
    }

    func resetBuffer() {
        lock.lock(); ringBuffer.removeAll(); lock.unlock()
    }
}
