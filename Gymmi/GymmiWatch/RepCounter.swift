import Foundation
import CoreML

// MARK: - Rep-counting engine
//
// Two interchangeable engines behind one protocol:
//  1. SignalRepCounter — pure signal processing (works today, no model file):
//     low-pass filtered acceleration magnitude -> adaptive-threshold peak
//     detection -> minimum-interval gating. Good for rhythmic exercises
//     (curls, presses, squats, jump rope...).
//  2. CoreMLRepCounter — the trained RepCountModel.mlmodelc,
//     embedded complete with weights from the user's own app file:
//       input  motionInput : Float32 (1, 3000, 12)  [60 s @ 50 Hz, 12 channels]
//              exInput     : Float32 (1, 1)          [exercise label index]
//       output repLabelOutput (1,3000,4) / repDetectionOutput (1,150,199)
//              / exLabelOutput (1,196)
// (Audit A: model.mil is truth. Detection head is 199 = 3 + 196:
// channels 0-2 = rep midpoint / center offset / width, channels 3-198 =
// per-exercise logits, all raw logits with no softmax/sigmoid. The 135
// in metadata.json is stale. exInput is a plain class index 0...195.)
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

/// CoreML rep counter using the trained RepCountModel embedded
/// from the user's own app file (weights included, unmodified).
///
/// Inference: sliding window over the most recent samples, front-padded
/// with zeros to the model's fixed 3000-sample (60 s @ 50 Hz) input, run
/// every 25 samples (0.5 s) on a background queue once at least 100
/// samples (2 s) exist. Rep events are decoded from repDetectionOutput
/// (1, 150, 199): channel 0 is the rep-midpoint logit over 150
/// time bins (20 samples = 0.4 s each), passed through a sigmoid here
/// (the head emits raw logits); channels 1-2 (center offset / width,
/// order per model metadata only) are not used for decoding, and
/// channels 3-198 are per-exercise logits in the same 196-class space.
/// Local maxima above threshold with a refractory period become reps.
/// Bins are mapped back to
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
    private let stateLock = NSLock()
    private var generation = 0
    private var lastConsideredSampleIndex = -1
    private var lastRepSampleIndex = -1000
    private var inferenceInFlight = false
    /// Exercise label index fed to exInput: plain class index 0...195
    /// in the shared 196-class space (detected class when known).
    private var _exerciseLabelIndex: Int = 0
    var exerciseLabelIndex: Int {
        get {
            stateLock.lock(); defer { stateLock.unlock() }
            return _exerciseLabelIndex
        }
        set {
            stateLock.lock(); defer { stateLock.unlock() }
            _exerciseLabelIndex = min(195, max(0, newValue))
        }
    }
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
        stateLock.lock()
        generation += 1
        window.removeAll()
        samplesSinceInference = 0
        totalSamples = 0
        lastConsideredSampleIndex = -1
        lastRepSampleIndex = -1000
        lastPeakProbability = 0
        inferenceCount = 0
        stateLock.unlock()
        fallback.reset()
    }

    func process(_ sample: MotionSample) {
        guard let model else {
            fallback.process(sample)
            return
        }
        stateLock.lock()
        window.append(sample)
        if window.count > windowSize { window.removeFirst(window.count - windowSize) }
        totalSamples += 1
        samplesSinceInference += 1
        guard window.count >= minSamples, samplesSinceInference >= stride, !inferenceInFlight else {
            stateLock.unlock()
            return
        }
        samplesSinceInference = 0
        inferenceInFlight = true
        let snapshot = window
        let total = totalSamples
        let label = _exerciseLabelIndex
        let runGeneration = generation
        stateLock.unlock()
        inferenceQueue.async { [weak self] in
            self?.runInference(
                model: model, samples: snapshot, totalSamples: total,
                label: label, runGeneration: runGeneration)
            guard let self else { return }
            self.stateLock.lock()
            self.inferenceInFlight = false
            self.stateLock.unlock()
        }
    }

    private func runInference(
        model: MLModel, samples: [MotionSample], totalSamples total: Int,
        label: Int, runGeneration: Int
    ) {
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
        let bins = detection.shape[1].intValue          // 150
        let channels = detection.shape[2].intValue      // 199 = 3 + 196
        guard bins > 2, channels == 199 else { return }
        let samplesPerBin = Double(windowSize) / Double(bins)   // 20
        let windowStartSample = total - samples.count   // absolute index of samples[0]
        func probability(_ bin: Int) -> Double {
            // Channel 0 is a raw logit; sigmoid maps it to 0...1.
            let logit = detection[[0, NSNumber(value: bin), 0]].doubleValue
            return 1.0 / (1.0 + exp(-logit))
        }
        // Discard stale results if reset() was called while inference was running.
        stateLock.lock()
        guard runGeneration == generation else {
            stateLock.unlock()
            return
        }
        inferenceCount += 1
        var peak = 0.0
        var detectedReps = 0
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
            detectedReps += 1
        }
        lastPeakProbability = peak
        lastConsideredSampleIndex = max(lastConsideredSampleIndex, total - 10)
        stateLock.unlock()
        for _ in 0..<detectedReps {
            onRep?()
        }
    }
}
