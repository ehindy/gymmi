import Foundation

/// תרגיל מספריית התרגילים של Gymmi (נטען מ־exercises.json).
struct Exercise: Codable, Identifiable, Hashable {
    let uuid: String
    let slug: String            // a
    let name: String            // nam
    let alternatives: String?   // alt
    let primary: String?        // pri
    let secondary: String?      // sec
    let primaryMetric: String?  // pMet
    let altMetrics: String?     // aMet
    let defaultWeightLbs: Int?  // lbs
    let equipmentRaw: String?   // eqp
    let calorieCoefficient: Double? // calC
    let level: Int?             // tvl
    let repBased: Int?          // rep
    let halfWeight: Bool?       // hlv
    let weighted: Bool?         // wgt
    let noWeight: Bool?         // nwt
    let popularity: Int?        // pop
    let hash: String?           // hsh
    let tagsRaw: String?        // ts

    var id: String { uuid }

    enum CodingKeys: String, CodingKey {
        case uuid
        case slug = "a"
        case name = "nam"
        case alternatives = "alt"
        case primary = "pri"
        case secondary = "sec"
        case primaryMetric = "pMet"
        case altMetrics = "aMet"
        case defaultWeightLbs = "lbs"
        case equipmentRaw = "eqp"
        case calorieCoefficient = "calC"
        case level = "tvl"
        case repBased = "rep"
        case halfWeight = "hlv"
        case weighted = "wgt"
        case noWeight = "nwt"
        case popularity = "pop"
        case hash = "hsh"
        case tagsRaw = "ts"
    }

    var primaryMuscles: [String] { Self.split(primary) }
    var secondaryMuscles: [String] { Self.split(secondary) }
    var equipment: [String] { Self.split(equipmentRaw) }
    var tags: [String] { Self.split(tagsRaw) }
    var alternativeNames: [String] { Self.split(alternatives) }

    private static func split(_ raw: String?) -> [String] {
        (raw ?? "").split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    /// שם קריא לקבוצת שריר, למשל hipFlexors -> Hip Flexors
    static func displayName(for raw: String) -> String {
        var out = ""
        for ch in raw {
            if ch.isUppercase && !out.isEmpty { out += " " }
            out.append(ch)
        }
        return out.prefix(1).uppercased() + out.dropFirst()
    }
}

// MARK: - Decoded field semantics (audit C)
//
// The JSON keys are terse; their meanings were decoded in the data audit:
//   tvl  double-weight multiplier for Total Volume Lifted (1 or 2).
//        Weight is logged per hand and doubled for volume.
//   rep  rep factor (1 or 2): unilateral work, reps counted per side.
//   hlv  half reps: each logged rep is a half rep (left+right = 1).
//   wgt  allows external weight.  nwt  negative weight (assisted).
//   calC calorie coefficient 0...1 (exact original formula unknown).
//   pop  popularity 30...100.     lbs  default weight in pounds.
extension Exercise {
    var primaryMetricValue: String { primaryMetric ?? "reps" }
    var isTimePrimary: Bool { primaryMetricValue == "time" }
    var isDistancePrimary: Bool { primaryMetricValue == "distance" }
    var isRepsPrimary: Bool { primaryMetricValue == "reps" }
    var allowedMetrics: [String] { Self.split(altMetrics) }

    /// tvl: 2 for two-implement work (dumbbells, double cables...).
    var doubleWeightMultiplier: Double { Double(level ?? 1) }
    var isDoubleWeight: Bool { (level ?? 1) == 2 }
    /// rep: 2 for single-arm/single-leg work.
    var repFactor: Int { repBased ?? 1 }
    var isUnilateral: Bool { repFactor == 2 }
    /// hlv: alternating movements where left+right counts as one rep.
    var isHalfReps: Bool { halfWeight ?? false }
    /// wgt: external weight can be added (false = pure bodyweight/time).
    var allowsExternalWeight: Bool { weighted ?? true }
    /// nwt: assistance entered as negative load (3 machine-assisted).
    var allowsNegativeWeight: Bool { noWeight ?? false }
    var calorieCoefficientValue: Double { calorieCoefficient ?? 0 }
    var popularityValue: Int { popularity ?? 50 }

    /// Default/suggested starting weight converted to kg (lbs may be
    /// negative for assisted exercises, 0 for bodyweight).
    var defaultWeightKg: Double { Double(defaultWeightLbs ?? 0) * 0.45359237 }

    /// Equipment tokens, or ["bodyweight"] when none are listed
    /// (116 exercises have no eqp = bodyweight/no-equipment).
    var equipmentOrBodyweight: [String] { equipment.isEmpty ? ["bodyweight"] : equipment }

    static func equipmentDisplayName(_ raw: String) -> String {
        switch raw {
        case "bodyweight", "bodyWeight": return "Bodyweight"
        case "machine": return "Machines"
        case "ezBar": return "EZ Bar"
        case "smithMachine": return "Smith Machine"
        case "trapBar": return "Trap Bar"
        case "suspensionTrainer": return "Suspension Trainer"
        case "stabilityBall": return "Stability Ball"
        case "balanceTrainer": return "Balance Trainer"
        case "medicineBall": return "Medicine Ball"
        case "other": return "Other / Bench"
        default: return displayName(for: raw)
        }
    }

    static func tagDisplayName(_ raw: String) -> String {
        switch raw {
        case "hiit": return "HIIT"
        case "mobilityWarmup": return "Mobility / Warm-Up"
        default: return displayName(for: raw)
        }
    }
}
