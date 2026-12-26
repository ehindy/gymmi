import Foundation
import CoreML

// MARK: - Exercise detection
//
// Mirrors the original ExerciseDetectionModel interface:
//   input  motionInput : Float32 (1, 100, 12)  [2 s @ 50 Hz, 12 channels]
//          variantIdx  : Float32 (1, 1)
//   output exLabelOutput : softmax over 196 exercise labels
//          embeddings    : (1, 128) L2-normalized
// (Audit A: the compiled model.mil is truth — 196 classes. The 201 in
// metadata.json inside the .mlmodelc is stale.)
// The original trained ExerciseDetectionModel.mlmodelc (weights included,
// unmodified) is embedded from the user's own app file and is the primary
// detector. Its 196 output classes could not be mapped to exercise names
// from the extracted data (no label table in the bundle, exercises JSON,
// strings or model.mil), so the UI shows the top class index + softmax
// confidence and the user-selected exercise stays authoritative for
// logging. A feature heuristic remains only as a load-failure fallback.

enum MovementPattern: String {
    case still
    case rhythmicVertical      // squats, presses, jump rope
    case rhythmicRotational    // curls, extensions
    case rhythmicHorizontal    // rows, push/pull in the horizontal plane
    case locomotion            // walking / running steps
    case unknown

    var displayName: String {
        switch self {
        case .still: return "Still / rest"
        case .rhythmicVertical: return "Vertical movement (squat/press-like)"
        case .rhythmicRotational: return "Rotational movement (curl-like)"
        case .rhythmicHorizontal: return "Horizontal push/pull (row-like)"
        case .locomotion: return "Walking / running"
        case .unknown: return "Unknown movement"
        }
    }
}

/// Movement estimate. When isModelBased is true it comes from the
/// original trained ExerciseDetectionModel softmax (topClassIndex /
/// topClassConfidence); otherwise it is the heuristic fallback and must
/// be presented as estimated.
struct MovementEstimate {
    var pattern: MovementPattern
    /// 0...1: model softmax confidence, or heuristic margin score.
    var confidence: Double
    var dominantFrequencyHz: Double
    var dominantAxis: String
    var isModelBased: Bool
    /// Top softmax class (0..<196) when model-based; name mapping unknown.
    var topClassIndex: Int? = nil
    var topClassConfidence: Double? = nil
    /// Runner-up class, for diagnostics / future label mapping.
    var secondClassIndex: Int? = nil
    var secondClassConfidence: Double? = nil
}

protocol ExerciseDetecting: AnyObject {
    func classify(samples: [MotionSample]) -> MovementPattern
}

final class ExerciseDetector: ExerciseDetecting {
    private let model: MLModel?

    var isModelLoaded: Bool { model != nil }

    init() {
        if let url = Bundle.main.url(forResource: "ExerciseDetectionModel", withExtension: "mlmodelc") {
            let config = MLModelConfiguration()
            config.computeUnits = .cpuAndNeuralEngine
            model = try? MLModel(contentsOf: url, configuration: config)
        } else {
            model = nil
        }
    }

    func classify(samples: [MotionSample]) -> MovementPattern {
        estimate(samples: samples).pattern
    }

    func estimate(samples: [MotionSample]) -> MovementEstimate {
        if let model, samples.count >= 100,
           let result = classifyWithModel(model, samples: Array(samples.suffix(100))) {
            return result
        }
        return estimateHeuristic(samples: samples)
    }

    /// Number of exercise classes in the shared 196-class label space
    /// (same space as RepCountModel's exLabelOutput and exInput 0...195).
    static let classCount = 196

    /// Real inference: 100-sample (2 s) sliding window -> softmax over
    /// 196 exercise classes. variantIdx is fed 0 (its exact semantics —
    /// a 0-9 FiLM-style variant gate; meaning not recoverable).
    private func classifyWithModel(_ model: MLModel, samples: [MotionSample]) -> MovementEstimate? {
        guard let motionInput = try? MLMultiArray(shape: [1, 100, 12], dataType: .float32),
              let variantIdx = try? MLMultiArray(shape: [1, 1], dataType: .float32) else { return nil }
        let ptr = motionInput.dataPointer.bindMemory(to: Float.self, capacity: 100 * 12)
        for (i, s) in samples.enumerated() {
            for (c, value) in s.channels.enumerated() {
                ptr[i * 12 + c] = Float(value)
            }
        }
        variantIdx[[0, 0]] = 0
        let provider = try? MLDictionaryFeatureProvider(dictionary: [
            "motionInput": MLFeatureValue(multiArray: motionInput),
            "variantIdx": MLFeatureValue(multiArray: variantIdx)
        ])
        guard let provider,
              let output = try? model.prediction(from: provider),
              let scores = output.featureValue(for: "exLabelOutput")?.multiArrayValue,
              scores.count == Self.classCount else { return nil }
        var ranked: [(index: Int, value: Double)] = []
        ranked.reserveCapacity(scores.count)
        for i in 0..<scores.count {
            ranked.append((i, scores[i].doubleValue))
        }
        ranked.sort { $0.value > $1.value }
        let top = ranked[0]
        let second = ranked[1]
        return MovementEstimate(
            pattern: .unknown,
            confidence: top.value,
            dominantFrequencyHz: 0,
            dominantAxis: "-",
            isModelBased: true,
            topClassIndex: top.index,
            topClassConfidence: top.value,
            secondClassIndex: second.index,
            secondClassConfidence: second.value)
    }

    // MARK: Feature/template heuristic (fallback only, estimated, not ML)
    //
    // Features over the window: per-axis acceleration std (dominant axis),
    // magnitude amplitude, dominant frequency from smoothed-magnitude peaks,
    // rhythm regularity (peak-interval variation), rotation energy per axis,
    // and gravity orientation (wrist/forearm posture). Each movement
    // category is a prototype scored against these features; confidence
    // comes from the winning margin and regularity.

    private func estimateHeuristic(samples: [MotionSample]) -> MovementEstimate {
        guard samples.count >= 25 else {
            return MovementEstimate(pattern: .unknown, confidence: 0,
                                    dominantFrequencyHz: 0, dominantAxis: "-",
                                    isModelBased: false)
        }
        let duration = max(0.5, samples.last!.timestamp - samples.first!.timestamp)
        let magnitudes = samples.map(\.accelerationMagnitude)
        let mean = magnitudes.reduce(0, +) / Double(magnitudes.count)
        let variance = magnitudes.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(magnitudes.count)
        let amplitude = sqrt(variance)

        func std(_ values: [Double]) -> Double {
            let m = values.reduce(0, +) / Double(values.count)
            return sqrt(values.reduce(0) { $0 + ($1 - m) * ($1 - m) } / Double(values.count))
        }
        let axisStd = [
            std(samples.map { $0.userAcceleration.x }),
            std(samples.map { $0.userAcceleration.y }),
            std(samples.map { $0.userAcceleration.z })
        ]
        let axisNames = ["x", "y", "z"]
        let dominantAxisIdx = axisStd.indices.max { axisStd[$0] < axisStd[$1] } ?? 2
        let verticalShare = axisStd[2] / max(0.001, axisStd.reduce(0, +))
        let horizontalShare = (axisStd[0] + axisStd[1]) / max(0.001, axisStd.reduce(0, +))

        let rotation = [
            samples.reduce(0) { $0 + abs($1.rotationRate.x) } / Double(samples.count),
            samples.reduce(0) { $0 + abs($1.rotationRate.y) } / Double(samples.count),
            samples.reduce(0) { $0 + abs($1.rotationRate.z) } / Double(samples.count)
        ]
        let rotationEnergy = rotation.reduce(0, +)

        // Gravity orientation: dominant mean-gravity axis tells posture
        // (e.g. forearm hanging vs. raised / lying).
        let gravityMean = [
            samples.reduce(0) { $0 + $1.gravity.x } / Double(samples.count),
            samples.reduce(0) { $0 + $1.gravity.y } / Double(samples.count),
            samples.reduce(0) { $0 + $1.gravity.z } / Double(samples.count)
        ]
        let gravityDominant = gravityMean.indices.max { abs(gravityMean[$0]) < abs(gravityMean[$1]) } ?? 2

        // Dominant frequency + regularity from peaks of smoothed magnitude.
        let smoothed = smooth(magnitudes, window: 5)
        let threshold = mean + 0.4 * amplitude
        var peakTimes: [Double] = []
        if smoothed.count > 2 {
            for i in 1..<(smoothed.count - 1)
            where smoothed[i] > threshold && smoothed[i] >= smoothed[i - 1] && smoothed[i] > smoothed[i + 1] {
                let t = samples[i].timestamp
                if peakTimes.last.map({ t - $0 >= 0.3 }) ?? true { peakTimes.append(t) }
            }
        }
        let frequency = peakTimes.count >= 2
            ? Double(peakTimes.count - 1) / max(0.1, peakTimes.last! - peakTimes.first!)
            : Double(peakTimes.count) / duration
        var regularity = 0.5
        if peakTimes.count >= 3 {
            let intervals = zip(peakTimes.dropFirst(), peakTimes).map { $0 - $1 }
            let m = intervals.reduce(0, +) / Double(intervals.count)
            if m > 0 { regularity = max(0, min(1, 1 - std(intervals) / m)) }
        }

        if amplitude < 0.03 && rotationEnergy < 0.2 {
            return MovementEstimate(pattern: .still, confidence: 0.9,
                                    dominantFrequencyHz: 0,
                                    dominantAxis: axisNames[dominantAxisIdx],
                                    isModelBased: false)
        }

        // Prototype scoring.
        var scores: [(MovementPattern, Double)] = []
        // Locomotion: step frequency, strong vertical bounce.
        scores.append((.locomotion,
            band(frequency, 1.2, 3.2) * 2 + verticalShare * 1.5 + min(1, amplitude / 0.5)))
        // Vertical strength: slow rhythm, vertical dominant.
        scores.append((.rhythmicVertical,
            band(frequency, 0.15, 1.1) * 2 + verticalShare * 2 + regularity))
        // Rotational: gyro dominates, forearm orientation changes.
        scores.append((.rhythmicRotational,
            min(1, rotationEnergy / 2.5) * 2.5 + band(frequency, 0.15, 1.2) + regularity * 0.5))
        // Horizontal push/pull: x/y dominant, slow rhythm, less rotation.
        scores.append((.rhythmicHorizontal,
            horizontalShare * 2 + band(frequency, 0.15, 1.1) * 1.5
                + (gravityDominant != 2 ? 0.5 : 0) + regularity * 0.5))

        let ranked = scores.sorted { $0.1 > $1.1 }
        let best = ranked[0]
        let margin = best.1 - ranked[1].1
        let confidence = max(0.25, min(0.9, 0.35 + margin * 0.18 + regularity * 0.25))
        return MovementEstimate(
            pattern: best.1 < 1.2 ? .unknown : best.0,
            confidence: best.1 < 1.2 ? 0.2 : confidence,
            dominantFrequencyHz: frequency,
            dominantAxis: axisNames[dominantAxisIdx],
            isModelBased: false)
    }

    /// 1 inside [lo, hi], fading to 0 outside.
    private func band(_ value: Double, _ lo: Double, _ hi: Double) -> Double {
        if value >= lo && value <= hi { return 1 }
        let distance = value < lo ? lo - value : value - hi
        return max(0, 1 - distance / max(0.2, hi - lo))
    }

    private func smooth(_ values: [Double], window: Int) -> [Double] {
        guard values.count > window else { return values }
        return values.indices.map { i in
            let lo = max(0, i - window / 2)
            let hi = min(values.count, lo + window)
            let slice = values[lo..<hi]
            return slice.reduce(0, +) / Double(slice.count)
        }
    }
}
