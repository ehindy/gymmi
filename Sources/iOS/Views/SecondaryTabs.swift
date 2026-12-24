import SwiftUI

enum StatsTimeframe: String, CaseIterable, Identifiable {
    case sevenDays = "Last 7 Days"
    case thirtyDays = "Last 30 Days"
    case allTime = "All Time"

    var id: String { rawValue }

    var hebrewLabel: String {
        switch self {
        case .sevenDays: return "7 ימים אחרונים"
        case .thirtyDays: return "30 ימים אחרונים"
        case .allTime: return "כל הזמן"
        }
    }

    var cutoffDate: Date? {
        switch self {
        case .sevenDays: return Calendar.current.date(byAdding: .day, value: -7, to: .now)
        case .thirtyDays: return Calendar.current.date(byAdding: .day, value: -30, to: .now)
        case .allTime: return nil
        }
    }
}

enum MuscleMetricMode: String, CaseIterable, Identifiable {
    case reps = "Reps"
    case sets = "Sets"
    case volume = "Volume"

    var id: String { rawValue }
}
