import Foundation
import CoreML

// MARK: - Rep-counting engine
//
// Two interchangeable engines behind one protocol:
//  1. SignalRepCounter — pure signal processing (works today, no model file):
//     low-pass filtered acceleration magnitude -> adaptive-threshold peak
//     detection -> minimum-interval gating. Good for rhythmic exercises
//     (curls, presses, squats, jump rope...).
//  2. CoreMLRepCounter — loads a trained RepCountModel (.mlmodelc) if one is
//     bundled with the watch app, mirroring the original model interface:
//       input  motionInput : Float32 (1, 3000, 12)  [60 s @ 50 Hz, 12 channels]
//              exInput     : Float32 (1, 1)          [exercise label index]
//       output repLabelOutput / repDetectionOutput / exLabelOutput
//     TODO(ML): the original trained weights were NOT extractable from the
//     app bundle (only model structure/metadata). Drop a retrained
//     RepCountModel.mlmodelc into the GymmiWatch target resources and this
//     engine activates automatically; until then it falls back to (1).

protocol RepCountingEngine: AnyObject {
    var onRep: (() -> Void)? { get set }
    func reset()
    func process(_ sample: MotionSample)
}

/// Signal-processing rep counter.
final class SignalRepCounter: RepCountingEngine {
    var onRep: (() -> Void)?

    // Tuning
    private let minRepInterval: TimeInterval = 0.45   // max ~2.2 reps/sec
    private let lowPassAlpha: Double = 0.18           // smoothing at 50 Hz
    private let thresholdFactor: Double = 0.45        // fraction of recent peak-to-valley range

    private var filtered: Double = 0
    private var recentMax: Double = 0
    private var recentMin: Double = .greatestFiniteMagnitude
    private var decay: Double = 0.995                 // per-sample range decay
    private var aboveThreshold = false
    private var lastRepTime: TimeInterval = 0
    private var primed = false

    func reset() {
        filtered = 0
        recentMax = 0
        recentMin = .greatestFiniteMagnitude
        aboveThreshold = false
        lastRepTime = 0
        primed = false
    }

    func process(_ sample: MotionSample) {
        let magnitude = sample.accelerationMagnitude
        if !primed { filtered = magnitude; primed = true }
        filtered += lowPassAlpha * (magnitude - filtered)

        // Track decaying peak/valley envelope for an adaptive threshold,
        // so light and heavy exercises both register.
        recentMax = max(filtered, recentMax * decay)
        recentMin = min(filtered, recentMin + (filtered - recentMin) * (1 - decay))
        let range = recentMax - recentMin
        guard range > 0.08 else { return } // ignore stillness / noise (<0.08 g swing)

        let threshold = recentMin + range * thresholdFactor
        if !aboveThreshold, filtered > threshold {
            aboveThreshold = true
        } else if aboveThreshold, filtered < threshold {
            aboveThreshold = false
            // A full up-down cycle completed -> one rep, gated by min interval.
            if sample.timestamp - lastRepTime >= minRepInterval {
                lastRepTime = sample.timestamp
                onRep?()
            }
        }
    }
}

/// CoreML rep counter (activates when RepCountModel.mlmodelc is bundled).
final class CoreMLRepCounter: RepCountingEngine {
    var onRep: (() -> Void)?
    private let model: MLModel?
    private let fallback = SignalRepCounter()
    private var window: [MotionSample] = []
    private let windowSize = 3000          // 60 s @ 50 Hz, as trained
    private let stride = 25                // re-run inference every 0.5 s
    private var samplesSinceInference = 0
    private var lastRepCountFromModel = 0
    /// Exercise label index fed to exInput; set when exercise changes.
    var exerciseLabelIndex: Int = 0

    var isModelLoaded: Bool { model != nil }

    init() {
        if let url = Bundle.main.url(forResource: "RepCountModel", withExtension: "mlmodelc") {
            model = try? MLModel(contentsOf: url)
        } else {
            model = nil // TODO(ML): bundle retrained RepCountModel.mlmodelc
        }
        fallback.onRep = { [weak self] in self?.onRep?() }
    }

    func reset() {
        window.removeAll()
        samplesSinceInference = 0
        lastRepCountFromModel = 0
        fallback.reset()
    }

    func process(_ sample: MotionSample) {
        guard let model else {
            fallback.process(sample)
            return
        }
        window.append(sample)
        if window.count > windowSize { window.removeFirst(window.count - windowSize) }
        samplesSinceInference += 1
        guard window.count == windowSize, samplesSinceInference >= stride else { return }
        samplesSinceInference = 0

        // Build (1, 3000, 12) motionInput + (1, 1) exInput.
        guard let motionInput = try? MLMultiArray(shape: [1, NSNumber(value: windowSize), 12], dataType: .float32),
              let exInput = try? MLMultiArray(shape: [1, 1], dataType: .float32) else { return }
        for (i, s) in window.enumerated() {
            for (c, value) in s.channels.enumerated() {
                motionInput[[0, NSNumber(value: i), NSNumber(value: c)]] = NSNumber(value: Float(value))
            }
        }
        exInput[[0, 0]] = NSNumber(value: Float(exerciseLabelIndex))

        let provider = try? MLDictionaryFeatureProvider(dictionary: [
            "motionInput": MLFeatureValue(multiArray: motionInput),
            "exInput": MLFeatureValue(multiArray: exInput)
        ])
        guard let provider,
              let output = try? model.prediction(from: provider),
              let repDetection = output.featureValue(for: "repDetectionOutput")?.multiArrayValue
        else { return }

        // TODO(ML): decode repDetectionOutput (1, 150, 135) into rep events
        // once the retrained model's exact output semantics are known.
        // Placeholder: count probability peaks in the first channel.
        _ = repDetection
        _ = lastRepCountFromModel
    }
}
