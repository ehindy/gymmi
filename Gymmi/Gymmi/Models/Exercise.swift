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
