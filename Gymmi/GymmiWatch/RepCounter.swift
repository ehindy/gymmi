import Foundation
import CoreML

// MARK: - Rep-counting engine
//
// Two interchangeable engines behind one protocol:
//  1. SignalRepCounter — pure signal processing (works today, no model file):
//     low-pass filtered acceleration magnitude -> adaptive-threshold peak
//     detection -> minimum-interval gating. Good for rhythmic exercises
//     (curls, presses, squats, jump rope...).
//  2. CoreMLRepCounter — the original trained RepCountModel.mlmodelc,
//     embedded complete with weights from the user's own app file:
//       input  motionInput : Float32 (1, 3000, 12)  [60 s @ 50 Hz, 12 channels]
//              exInput     : Float32 (1, 1)          [exercise label index]
//       output repLabelOutput (1,3000,4) / repDetectionOutput (1,150,135)
//              / exLabelOutput (1,196)
//     Primary engine when the model loads; (1) is only a load-failure fallback.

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

/// CoreML rep counter using the original trained RepCountModel embedded
/// from the user's own app file (weights included, unmodified).
///
/// Inference: sliding window over the most recent samples, front-padded
/// with zeros to the model's fixed 3000-sample (60 s @ 50 Hz) input, run
/// every 25 samples (0.5 s) on a background queue once at least 100
/// samples (2 s) exist. Rep events are decoded from repDetectionOutput
/// (1, 150, 135): channel 0 is the rep-midpoint probability over 150
/// time bins (20 samples = 0.4 s each); local maxima above threshold
/// with a refractory period become reps. Bins are mapped back to
/// absolute sample indices so sliding windows never double-count.
/// Falls back to SignalRepCounter only if the model fails to load.
final class CoreMLRepCounter: RepCountingEngine {
    var onRep: (() -> Void)?
    private let model: MLModel?
    private let fallback = SignalRepCounter()
    private let inferenceQueue = DispatchQueue(label: "gymmi.repcount.inference", qos: .userInitiated)
    private var window: [MotionSample] = []
    private let windowSize = 3000          // 60 s @ 50 Hz, as trained
    private let stride = 25                // re-run inference every 0.5 s
    private let minSamples = 100           // start after 2 s (front zero-pad)
    private var samplesSinceInference = 0
    private var totalSamples = 0
    private var lastConsideredSampleIndex = -1
    private var lastRepSampleIndex = -1000
    private var inferenceInFlight = false
    /// Exercise label index fed to exInput (detected class when known).
    var exerciseLabelIndex: Int = 0
    /// Last rep-midpoint probability peak, for on-watch diagnostics.
    private(set) var lastPeakProbability: Double = 0
    private(set) var inferenceCount = 0

    var isModelLoaded: Bool { model != nil }

    init() {
        if let url = Bundle.main.url(forResource: "RepCountModel", withExtension: "mlmodelc") {
            let config = MLModelConfiguration()
            config.computeUnits = .cpuAndNeuralEngine
            model = try? MLModel(contentsOf: url, configuration: config)
        } else {
            model = nil
        }
        fallback.onRep = { [weak self] in self?.onRep?() }
    }

    func reset() {
        window.removeAll()
        samplesSinceInference = 0
        totalSamples = 0
        lastConsideredSampleIndex = -1
        lastRepSampleIndex = -1000
        lastPeakProbability = 0
        inferenceCount = 0
        fallback.reset()
    }

    func process(_ sample: MotionSample) {
        guard let model else {
            fallback.process(sample)
            return
        }
        window.append(sample)
        if window.count > windowSize { window.removeFirst(window.count - windowSize) }
        totalSamples += 1
        samplesSinceInference += 1
        guard window.count >= minSamples, samplesSinceInference >= stride, !inferenceInFlight else { return }
        samplesSinceInference = 0
        inferenceInFlight = true
        let snapshot = window
        let total = totalSamples
        let label = exerciseLabelIndex
        inferenceQueue.async { [weak self] in
            self?.runInference(model: model, samples: snapshot, totalSamples: total, label: label)
            self?.inferenceInFlight = false
        }
    }

    private func runInference(model: MLModel, samples: [MotionSample], totalSamples total: Int, label: Int) {
        guard let motionInput = try? MLMultiArray(shape: [1, NSNumber(value: windowSize), 12], dataType: .float32),
              let exInput = try? MLMultiArray(shape: [1, 1], dataType: .float32) else { return }
        // Front zero-pad: real samples occupy the tail of the 3000 window.
        let pad = windowSize - samples.count
        let ptr = motionInput.dataPointer.bindMemory(to: Float.self, capacity: windowSize * 12)
        for i in 0..<(windowSize * 12) { ptr[i] = 0 }
        for (i, s) in samples.enumerated() {
            let base = (pad + i) * 12
            for (c, value) in s.channels.enumerated() {
                ptr[base + c] = Float(value)
            }
        }
        exInput[[0, 0]] = NSNumber(value: Float(label))
        let provider = try? MLDictionaryFeatureProvider(dictionary: [
            "motionInput": MLFeatureValue(multiArray: motionInput),
            "exInput": MLFeatureValue(multiArray: exInput)
        ])
        guard let provider,
              let output = try? model.prediction(from: provider),
              let detection = output.featureValue(for: "repDetectionOutput")?.multiArrayValue,
              detection.shape.count == 3 else { return }
        inferenceCount += 1
        let bins = detection.shape[1].intValue          // 150
        let channels = detection.shape[2].intValue      // 135
        guard bins > 2, channels >= 1 else { return }
        let samplesPerBin = Double(windowSize) / Double(bins)   // 20
        let windowStartSample = total - samples.count   // absolute index of samples[0]
        func probability(_ bin: Int) -> Double {
            detection[[0, NSNumber(value: bin), 0]].doubleValue
        }
        var peak = 0.0
        for bin in 1..<(bins - 1) {
            let p = probability(bin)
            peak = max(peak, p)
            // Absolute sample index of this bin's center.
            let centerInWindow = Int((Double(bin) + 0.5) * samplesPerBin)
            let sampleIndex = windowStartSample + (centerInWindow - pad)
            guard sampleIndex > lastConsideredSampleIndex,
                  sampleIndex <= total - 10,          // need a little lookahead
                  p > 0.5, p >= probability(bin - 1), p >= probability(bin + 1),
                  sampleIndex - lastRepSampleIndex >= 23 else { continue }  // ~0.46 s refractory
            lastRepSampleIndex = sampleIndex
            onRep?()
        }
        lastPeakProbability = peak
        lastConsideredSampleIndex = max(lastConsideredSampleIndex, total - 10)
    }
}
