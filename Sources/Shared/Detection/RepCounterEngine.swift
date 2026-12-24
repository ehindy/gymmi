import Foundation
#if canImport(CoreMotion)
import CoreMotion
#endif

/// 12-channel wrist IMU sample (userAcceleration + gravity + rotationRate + attitude)
/// matching the shape required for personal CoreML exercise detection ([B, 100, 12])
/// and rep counting ([B, 3000, 12]) models.
public struct MotionSample: Codable {
    public let timestamp: TimeInterval
    // User acceleration (g)
    public let ax: Double
    public let ay: Double
    public let az: Double
    // Gravity vector (g)
    public let gx: Double
    public let gy: Double
    public let gz: Double
    // Gyroscope rotation rate (rad/s)
    public let rx: Double
    public let ry: Double
    public let rz: Double
    // Orientation attitude (rad)
    public let roll: Double
    public let pitch: Double
    public let yaw: Double
    public let label: String

    public var accelMagnitude: Double {
        sqrt(ax * ax + ay * ay + az * az)
    }

    public var gyroMagnitude: Double {
        sqrt(rx * rx + ry * ry + rz * rz)
    }

    /// Flat 12-feature vector suitable for MLMultiArray input.
    public var featureVector: [Float] {
        [
            Float(ax), Float(ay), Float(az),
            Float(gx), Float(gy), Float(gz),
            Float(rx), Float(ry), Float(rz),
            Float(roll), Float(pitch), Float(yaw)
        ]
    }
}

/// Result returned by an optional custom on-device CoreML exercise detector.
public struct ExercisePrediction {
    public let exerciseId: String
    public let confidence: Double
    public let embedding: [Float]
}

/// Plug-in interface for a user-trained CoreML `ExerciseDetectionModel`.
public protocol ExerciseDetectionProvider: AnyObject {
    func predict(window: [MotionSample], variantIndex: Int) -> ExercisePrediction?
}

/// Real-time on-device rep counter using exponential smoothing and hysteresis peak detection.
/// Buffers a rolling 12-channel window (up to 100 samples for detection, 3000 for rep counting)
/// and records labeled CSV datasets so you can train your own personal Create ML / CoreML models.
@MainActor
public final class RepCounterEngine: ObservableObject {
    public static let detectionWindowSize = 100
    public static let repWindowSize = 3000

    @Published public private(set) var currentReps: Int = 0
    @Published public private(set) var isTracking: Bool = false
    @Published public private(set) var isRecordingDataset: Bool = false
    @Published public private(set) var smoothedSignal: Double = 0
    @Published public private(set) var recordedSampleCount: Int = 0
    @Published public private(set) var detectedExerciseId: String?
    @Published public private(set) var detectionConfidence: Double = 0
    @Published public var onRepDetected: ((Int) -> Void)?

    public var customDetector: ExerciseDetectionProvider?

    private var threshold: Double = 0.45
    private var minRepDuration: TimeInterval = 0.7
    private var alpha: Double = 0.22 // Low-pass filter factor
    private var isAboveThreshold: Bool = false
    private var lastRepTimestamp: TimeInterval = 0
    private var activeLabel: String = ""
    private var rollingWindow: [MotionSample] = []
    private var recordedSamples: [MotionSample] = []

    #if canImport(CoreMotion)
    private let motionManager = CMMotionManager()
    #endif

    public init() {}

    public func configure(for exercise: ExerciseDefinition?) {
        threshold = exercise?.motionThreshold ?? 0.45
        minRepDuration = exercise?.minRepDuration ?? 0.7
        activeLabel = exercise?.id ?? "unknown"
    }

    public func start(for exercise: ExerciseDefinition? = nil, recordDataset: Bool = false) {
        configure(for: exercise)
        currentReps = 0
        isAboveThreshold = false
        lastRepTimestamp = 0
        smoothedSignal = 0
        isTracking = true
        isRecordingDataset = recordDataset
        rollingWindow.removeAll(keepingCapacity: true)
        recordedSamples.removeAll(keepingCapacity: true)
        recordedSampleCount = 0
        detectedExerciseId = exercise?.id
        detectionConfidence = 0

        #if canImport(CoreMotion)
        guard motionManager.isDeviceMotionAvailable else { return }
        motionManager.deviceMotionUpdateInterval = 1.0 / 50.0 // 50 Hz
        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let motion else { return }
            let sample = MotionSample(
                timestamp: motion.timestamp,
                ax: motion.userAcceleration.x,
                ay: motion.userAcceleration.y,
                az: motion.userAcceleration.z,
                gx: motion.gravity.x,
                gy: motion.gravity.y,
                gz: motion.gravity.z,
                rx: motion.rotationRate.x,
                ry: motion.rotationRate.y,
                rz: motion.rotationRate.z,
                roll: motion.attitude.roll,
                pitch: motion.attitude.pitch,
                yaw: motion.attitude.yaw,
                label: self.activeLabel
            )
            self.process(sample)
        }
        #endif
    }

    public func stop() -> [MotionSample] {
        isTracking = false
        isRecordingDataset = false
        #if canImport(CoreMotion)
        motionManager.stopDeviceMotionUpdates()
        #endif
        return recordedSamples
    }

    public func resetReps() {
        currentReps = 0
        lastRepTimestamp = 0
        isAboveThreshold = false
        rollingWindow.removeAll(keepingCapacity: true)
    }

    public func adjustReps(by delta: Int) {
        currentReps = max(0, currentReps + delta)
    }

    /// Processes a single 12-channel IMU sample (also directly testable in unit tests).
    public func process(_ sample: MotionSample) {
        guard isTracking else { return }

        rollingWindow.append(sample)
        if rollingWindow.count > Self.repWindowSize {
            rollingWindow.removeFirst(rollingWindow.count - Self.repWindowSize)
        }

        if isRecordingDataset {
            recordedSamples.append(sample)
            recordedSampleCount = recordedSamples.count
        }

        // Run optional user-supplied CoreML detector every 50 samples (~1s @ 50Hz)
        if let detector = customDetector,
           rollingWindow.count >= Self.detectionWindowSize,
           rollingWindow.count % 50 == 0 {
            let slice = Array(rollingWindow.suffix(Self.detectionWindowSize))
            if let prediction = detector.predict(window: slice, variantIndex: 0), prediction.confidence >= 0.6 {
                detectedExerciseId = prediction.exerciseId
                detectionConfidence = prediction.confidence
            }
        }

        // Combined kinetic energy metric from linear acceleration and wrist rotation.
        let rawEnergy = sample.accelMagnitude + (0.25 * sample.gyroMagnitude)
        smoothedSignal = (alpha * rawEnergy) + ((1.0 - alpha) * smoothedSignal)

        let upperThreshold = threshold
        let lowerThreshold = threshold * 0.55

        if !isAboveThreshold && smoothedSignal >= upperThreshold {
            isAboveThreshold = true
        } else if isAboveThreshold && smoothedSignal <= lowerThreshold {
            isAboveThreshold = false
            if lastRepTimestamp == 0 || (sample.timestamp - lastRepTimestamp) >= minRepDuration {
                lastRepTimestamp = sample.timestamp
                currentReps += 1
                onRepDetected?(currentReps)
            }
        }
    }

    /// Exports recorded 12-channel IMU samples as CSV for training a personal Create ML / CoreML model.
    public static func exportDatasetCSV(samples: [MotionSample]) -> URL? {
        var csv = "timestamp,ax,ay,az,gx,gy,gz,rx,ry,rz,roll,pitch,yaw,label\n"
        for s in samples {
            csv += String(
                format: "%.4f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%@\n",
                s.timestamp, s.ax, s.ay, s.az, s.gx, s.gy, s.gz, s.rx, s.ry, s.rz, s.roll, s.pitch, s.yaw, s.label
            )
        }
        let filename = "gymmi_motion_12ch_\(Int(Date().timeIntervalSince1970)).csv"
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(filename)
        do {
            try csv.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }
}
