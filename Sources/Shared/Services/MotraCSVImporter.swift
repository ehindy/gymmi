import Foundation

/// Imports exported workout history CSV files (e.g., from Motra: You -> Settings -> Export Workout data).
/// Handles flexible column names (Workout, Date, Exercise, Reps, Weight, Unit, Set) safely.
public enum MotraCSVImporter {
    public struct ImportResult {
        public let workouts: [WorkoutSession]
        public let importedSetsCount: Int
        public let skippedRows: Int
    }

    public static func parse(csvString: String) -> ImportResult {
        let lines = csvString
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .split(separator: "\n", omittingEmptySubsequences: true)
            .map(String.init)

        guard lines.count >= 2 else {
            return ImportResult(workouts: [], importedSetsCount: 0, skippedRows: 0)
        }

        let headers = parseCSVLine(lines[0]).map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }

        func columnIndex(_ candidates: [String]) -> Int? {
            for candidate in candidates {
                if let idx = headers.firstIndex(where: { $0 == candidate || $0.contains(candidate) }) {
                    return idx
                }
            }
            return nil
        }

        let dateIdx = columnIndex(["date", "started", "timestamp", "time"])
        let titleIdx = columnIndex(["workout", "title", "routine", "session"])
        let exerciseIdx = columnIndex(["exercise", "movement", "name"])
        let repsIdx = columnIndex(["reps", "repetitions"])
        let weightIdx = columnIndex(["weight", "load"])
        let unitIdx = columnIndex(["unit"])
        let warmupIdx = columnIndex(["warmup", "warm-up"])

        var sessionsByKey: [String: WorkoutSession] = [:]
        var sessionOrder: [String] = []
        var importedSets = 0
        var skipped = 0

        let isoFormatter = ISO8601DateFormatter()
        let fallbackFormatters: [DateFormatter] = [
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd HH:mm",
            "yyyy-MM-dd",
            "MM/dd/yyyy HH:mm",
            "dd/MM/yyyy HH:mm"
        ].map { format in
            let df = DateFormatter()
            df.locale = Locale(identifier: "en_US_POSIX")
            df.dateFormat = format
            return df
        }

        func parseDate(_ raw: String) -> Date {
            if let d = isoFormatter.date(from: raw) { return d }
            for df in fallbackFormatters {
                if let d = df.date(from: raw) { return d }
            }
            return .now
        }

        for line in lines.dropFirst() {
            let cols = parseCSVLine(line)
            guard let exerciseIdx, exerciseIdx < cols.count else {
                skipped += 1
                continue
            }

            let exerciseName = cols[exerciseIdx].trimmingCharacters(in: .whitespacesAndNewlines)
            guard !exerciseName.isEmpty else {
                skipped += 1
                continue
            }

            let dateStr = (dateIdx.flatMap { $0 < cols.count ? cols[$0] : nil } ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let workoutTitle = (titleIdx.flatMap { $0 < cols.count ? cols[$0] : nil } ?? "Imported Workout").trimmingCharacters(in: .whitespacesAndNewlines)
            let reps = Int((repsIdx.flatMap { $0 < cols.count ? cols[$0] : nil } ?? "0").trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
            let rawWeight = Double((weightIdx.flatMap { $0 < cols.count ? cols[$0] : nil } ?? "0").trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
            let unitStr = (unitIdx.flatMap { $0 < cols.count ? cols[$0] : nil } ?? "kg").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let weightKg = unitStr.contains("lb") ? rawWeight / 2.20462 : rawWeight
            let warmupStr = (warmupIdx.flatMap { $0 < cols.count ? cols[$0] : nil } ?? "").lowercased()
            let isWarmup = warmupStr == "true" || warmupStr == "1" || warmupStr == "yes" || warmupStr.contains("warm")

            let workoutDate = parseDate(dateStr)
            let dayKey = Calendar.current.startOfDay(for: workoutDate).description
            let sessionKey = "\(dayKey)|\(workoutTitle)"

            if sessionsByKey[sessionKey] == nil {
                sessionsByKey[sessionKey] = WorkoutSession(
                    title: workoutTitle.isEmpty ? "Imported Workout" : workoutTitle,
                    startedAt: workoutDate,
                    endedAt: workoutDate.addingTimeInterval(3600),
                    notes: "Imported from CSV"
                )
                sessionOrder.append(sessionKey)
            }

            let matchedId = ExerciseCatalog.defaultExercises.first {
                $0.name.lowercased() == exerciseName.lowercased()
            }?.id ?? exerciseName.lowercased().replacingOccurrences(of: " ", with: "_")

            let existingSetCount = sessionsByKey[sessionKey]?.sets.filter { $0.exerciseId == matchedId }.count ?? 0
            let workoutSet = WorkoutSet(
                exerciseId: matchedId,
                exerciseName: exerciseName,
                setIndex: existingSetCount + 1,
                reps: reps,
                weightKg: weightKg,
                isWarmup: isWarmup,
                isAutoDetected: false,
                completedAt: workoutDate
            )
            sessionsByKey[sessionKey]?.sets.append(workoutSet)
            importedSets += 1
        }

        let workouts = sessionOrder.compactMap { sessionsByKey[$0] }.sorted { $0.startedAt > $1.startedAt }
        return ImportResult(workouts: workouts, importedSetsCount: importedSets, skippedRows: skipped)
    }

    private static func parseCSVLine(_ line: String) -> [String] {
        var result: [String] = []
        var current = ""
        var inQuotes = false

        for char in line {
            if char == "\"" {
                inQuotes.toggle()
            } else if char == "," && !inQuotes {
                result.append(current)
                current = ""
            } else {
                current.append(char)
            }
        }
        result.append(current)
        return result
    }
}
