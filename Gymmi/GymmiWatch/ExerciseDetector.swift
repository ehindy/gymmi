import Foundation
import CoreML

// MARK: - Exercise detection
//
// Mirrors the original ExerciseDetectionModel interface:
//   input  motionInput : Float32 (1, 100, 12)  [2 s @ 50 Hz, 12 channels]
//          variantIdx  : Float32 (1, 1)
//   output exLabelOutput : softmax over ~201 exercise labels
//          embeddings    : (1, 128)
// TODO(ML): original trained weights were not extractable. Until a retrained
// ExerciseDetectionModel.mlmodelc is bundled, a simple motion-feature
// heuristic classifies movement patterns (still / rhythmic-vertical /
// rhythmic-rotational / locomotion) as a placeholder signal.

enum MovementPattern: String {
    case still
    case rhythmicVertical      // squats, presses, jump rope
    case rhythmicRotational    // curls, extensions
    case locomotion            // walking / running steps
    case unknown
}

protocol ExerciseDetecting: AnyObject {
    func classify(samples: [MotionSample]) -> MovementPattern
}

final class ExerciseDetector: ExerciseDetecting {
    private let model: MLModel?

    var isModelLoaded: Bool { model != nil }

    init() {
        if let url = Bundle.main.url(forResource: "ExerciseDetectionModel", withExtension: "mlmodelc") {
            model = try? MLModel(contentsOf: url)
        } else {
            model = nil // TODO(ML): bundle retrained ExerciseDetectionModel.mlmodelc
        }
    }

    func classify(samples: [MotionSample]) -> MovementPattern {
        if let model, samples.count >= 100 {
            return classifyWithModel(model, samples: Array(samples.suffix(100)))
        }
        return classifyHeuristic(samples: samples)
    }

    private func classifyWithModel(_ model: MLModel, samples: [MotionSample]) -> MovementPattern {
        guard let motionInput = try? MLMultiArray(shape: [1, 100, 12], dataType: .float32),
              let variantIdx = try? MLMultiArray(shape: [1, 1], dataType: .float32) else { return .unknown }
        for (i, s) in samples.enumerated() {
            for (c, value) in s.channels.enumerated() {
                motionInput[[0, NSNumber(value: i), NSNumber(value: c)]] = NSNumber(value: Float(value))
            }
        }
        variantIdx[[0, 0]] = 0
        let provider = try? MLDictionaryFeatureProvider(dictionary: [
            "motionInput": MLFeatureValue(multiArray: motionInput),
            "variantIdx": MLFeatureValue(multiArray: variantIdx)
        ])
        guard let provider,
              let output = try? model.prediction(from: provider),
              output.featureValue(for: "exLabelOutput")?.multiArrayValue != nil
        else { return .unknown }
        // TODO(ML): map argmax label index -> exercise slug via label table
        // shipped with the retrained model.
        return .unknown
    }

    /// Feature heuristic over a motion window (placeholder until ML lands).
    private func classifyHeuristic(samples: [MotionSample]) -> MovementPattern {
        guard samples.count >= 25 else { return .unknown }
        let magnitudes = samples.map(\.accelerationMagnitude)
        let mean = magnitudes.reduce(0, +) / Double(magnitudes.count)
        let variance = magnitudes.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(magnitudes.count)
        let stdDev = sqrt(variance)
        if stdDev < 0.03 { return .still }

        // Rotational energy vs vertical acceleration energy.
        let rotationEnergy = samples.reduce(0.0) {
            $0 + abs($1.rotationRate.x) + abs($1.rotationRate.y) + abs($1.rotationRate.z)
        } / Double(samples.count)
        let verticalEnergy = samples.reduce(0.0) { $0 + abs($1.userAcceleration.z) } / Double(samples.count)

        if rotationEnergy > 2.2 { return .rhythmicRotational }
        if verticalEnergy > 0.25 && stdDev > 0.35 { return .locomotion }
        if verticalEnergy > 0.12 { return .rhythmicVertical }
        return .unknown
    }
}
