import Foundation
import Compression

/// Imports a Motra "Workouts Export" .xlsx file.
///
/// The export is a single sheet of repeated workout blocks:
///   <Title>
///   Workout Start | 2025-09-02 17:49:18
///   Workout End   | ...
///   Total Duration (seconds) | Total Sets | Burned Calories |
///   Total TVL (kgs) | Effort
///   Heart Rate Zones / Zone 1...Zone 5 / 3m 16s, 7m 19s, ...
///   All Sets
///   Exercise | Weight (kgs) | Reps | Time (seconds) | Distance (m) |
///   Rest Time (seconds) | Effort | Primary Muscle Groups | Note
///   ...one row per set, then a blank row, then the next workout.
///
/// XLSX is a ZIP of XML. This parser reads it with Foundation +
/// the Compression framework only (no third-party dependencies):
/// central-directory ZIP reader -> raw DEFLATE inflate -> XMLParser.
enum MotraImport {

    enum ImportError: LocalizedError {
        case notXLSX
        case missingSheet
        case noWorkoutsFound

        var errorDescription: String? {
            switch self {
            case .notXLSX: return "הקובץ אינו קובץ Excel ‏(.xlsx) תקין."
            case .missingSheet: return "לא נמצא גיליון נתונים בקובץ."
            case .noWorkoutsFound: return "לא נמצאו אימונים במבנה הייצוא של Motra."
            }
        }
    }

    /// Parses the export into workouts. `exerciseSlugByName` maps a
    /// lowercased exercise name to a library slug when known.
    static func parse(data: Data, exerciseSlugByName: [String: String]) throws -> [Workout] {
        let entries = try ZipReader.entries(in: data)
        guard let sheetName = entries.keys
            .filter({ $0.hasPrefix("xl/worksheets/") && $0.hasSuffix(".xml") })
            .sorted().first,
              let sheetData = entries[sheetName] else {
            throw ImportError.missingSheet
        }
        let sharedStrings = entries["xl/sharedStrings.xml"]
            .map { SharedStringsParser.parse($0) } ?? []
        let rows = SheetParser.parse(sheetData, sharedStrings: sharedStrings)
        let workouts = workouts(fromRows: rows, exerciseSlugByName: exerciseSlugByName)
        guard !workouts.isEmpty else { throw ImportError.noWorkoutsFound }
        return workouts
    }

    // MARK: Block parsing (mirrors the verified reference implementation)

    static func workouts(fromRows rows: [[String]], exerciseSlugByName: [String: String]) -> [Workout] {
        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "en_US_POSIX")
        dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        dateFormatter.timeZone = TimeZone.current

        func cell(_ row: [String], _ idx: Int) -> String {
            idx < row.count ? row[idx].trimmingCharacters(in: .whitespaces) : ""
        }

        var workouts: [Workout] = []
        var i = 0
        while i < rows.count {
            guard cell(rows[i], 0) == "Workout Start" else { i += 1; continue }
            let title = i > 0 ? cell(rows[i - 1], 0) : ""
            var workout = Workout(
                title: title.isEmpty ? "Imported Workout" : title,
                kind: .strength,
                date: dateFormatter.date(from: cell(rows[i], 1)) ?? Date())
            workout.entries = []
            var calories: Double?
            i += 1
            while i < rows.count {
                let label = cell(rows[i], 0)
                if label == "Workout End" {
                    workout.finishedAt = dateFormatter.date(from: cell(rows[i], 1))
                } else if label == "Burned Calories" {
                    calories = Double(cell(rows[i], 1))
                } else if label == "Effort" {
                    workout.effort = Int(Double(cell(rows[i], 1)) ?? 0)
                    if workout.effort == 0 { workout.effort = nil }
                } else if label == "Heart Rate Zones" {
                    // Header row (Zone 1...5) then the durations row.
                    if i + 2 < rows.count {
                        let zones = (0..<5).map { zoneDuration(cell(rows[i + 2], $0)) }
                        if zones.contains(where: { $0 > 0 }) {
                            workout.heartRateZoneSeconds = zones
                        }
                    }
                } else if label == "All Sets" {
                    i += 1 // header row
                    let header = i < rows.count ? rows[i] : []
                    let col = columnMap(header)
                    i += 1
                    while i < rows.count, !cell(rows[i], 0).isEmpty {
                        let row = rows[i]
                        let name = cell(row, col.exercise)
                        let set = WorkoutSet(
                            weightKg: Double(cell(row, col.weight)) ?? 0,
                            reps: Int(Double(cell(row, col.reps)) ?? 0),
                            completed: true,
                            restSeconds: Double(cell(row, col.rest)),
                            durationSeconds: Double(cell(row, col.time)),
                            distanceMeters: Double(cell(row, col.distance)))
                        let slug = exerciseSlugByName[name.lowercased()] ?? slugify(name)
                        if let eIdx = workout.entries.firstIndex(where: { $0.exerciseName == name }) {
                            workout.entries[eIdx].sets.append(set)
                        } else {
                            workout.entries.append(WorkoutEntry(
                                exerciseSlug: slug, exerciseName: name, sets: [set]))
                        }
                        i += 1
                    }
                    break
                }
                i += 1
            }
            workout.activeCalories = calories
            if workout.entries.isEmpty { workout.kind = .cardio }
            workouts.append(workout)
        }
        return workouts
    }

    private struct Columns {
        var exercise = 0, weight = 1, reps = 2, time = 3, distance = 4, rest = 5
    }

    private static func columnMap(_ header: [String]) -> Columns {
        var col = Columns()
        for (idx, raw) in header.enumerated() {
            let name = raw.lowercased()
            if name.contains("exercise") { col.exercise = idx }
            else if name.contains("weight") { col.weight = idx }
            else if name.contains("reps") { col.reps = idx }
            else if name.contains("time") && !name.contains("rest") { col.time = idx }
            else if name.contains("distance") { col.distance = idx }
            else if name.contains("rest") { col.rest = idx }
        }
        return col
    }

    /// "3m 16s" / "50m 12s" / "1h 2m 3s" / "0s" -> seconds.
    static func zoneDuration(_ raw: String) -> Double {
        var total = 0.0
        var number = ""
        for ch in raw {
            if ch.isNumber || ch == "." {
                number.append(ch)
            } else if ch == "h" || ch == "m" || ch == "s" {
                let value = Double(number) ?? 0
                total += value * (ch == "h" ? 3600 : ch == "m" ? 60 : 1)
                number = ""
            }
        }
        return total
    }

    private static func slugify(_ name: String) -> String {
        let parts = name.split { !$0.isLetter && !$0.isNumber }
        guard let first = parts.first else { return "importedExercise" }
        return first.lowercased() + parts.dropFirst().map { $0.capitalized }.joined()
    }
}

// MARK: - Minimal ZIP reader (stored + deflate entries)

private enum ZipReader {
    static func entries(in data: Data) throws -> [String: Data] {
        let bytes = [UInt8](data)
        guard bytes.count > 22 else { throw MotraImport.ImportError.notXLSX }
        func u16(_ offset: Int) -> Int {
            Int(bytes[offset]) | (Int(bytes[offset + 1]) << 8)
        }
        func u32(_ offset: Int) -> Int {
            Int(bytes[offset]) | (Int(bytes[offset + 1]) << 8)
                | (Int(bytes[offset + 2]) << 16) | (Int(bytes[offset + 3]) << 24)
        }
        // Find End Of Central Directory record (scan backwards).
        var eocd: Int?
        let minOffset = max(0, bytes.count - 22 - 65_536)
        var pos = bytes.count - 22
        while pos >= minOffset {
            if u32(pos) == 0x0605_4b50 { eocd = pos; break }
            pos -= 1
        }
        guard let eocd else { throw MotraImport.ImportError.notXLSX }
        let count = u16(eocd + 10)
        var offset = u32(eocd + 16)
        var result: [String: Data] = [:]
        for _ in 0..<count {
            guard offset + 46 <= bytes.count, u32(offset) == 0x0201_4b50 else { break }
            let method = u16(offset + 10)
            let compressedSize = u32(offset + 20)
            let uncompressedSize = u32(offset + 24)
            let nameLength = u16(offset + 28)
            let extraLength = u16(offset + 30)
            let commentLength = u16(offset + 32)
            let localOffset = u32(offset + 42)
            let nameStart = offset + 46
            guard nameStart + nameLength <= bytes.count else { break }
            let name = String(decoding: bytes[nameStart..<(nameStart + nameLength)], as: UTF8.self)
            // Local header: name/extra lengths may differ from central.
            if localOffset + 30 <= bytes.count, u32(localOffset) == 0x0403_4b50 {
                let localNameLength = u16(localOffset + 26)
                let localExtraLength = u16(localOffset + 28)
                let dataStart = localOffset + 30 + localNameLength + localExtraLength
                let dataEnd = min(bytes.count, dataStart + compressedSize)
                if dataStart <= dataEnd {
                    let payload = Data(bytes[dataStart..<dataEnd])
                    switch method {
                    case 0:
                        result[name] = payload
                    case 8:
                        if let inflated = inflate(payload, expectedSize: uncompressedSize) {
                            result[name] = inflated
                        }
                    default:
                        break
                    }
                }
            }
            offset = nameStart + nameLength + extraLength + commentLength
        }
        guard !result.isEmpty else { throw MotraImport.ImportError.notXLSX }
        return result
    }

    /// Raw DEFLATE inflate via the Compression framework
    /// (COMPRESSION_ZLIB is raw DEFLATE, RFC 1951 — exactly ZIP method 8).
    private static func inflate(_ data: Data, expectedSize: Int) -> Data? {
        guard expectedSize > 0 else { return Data() }
        var destination = Data(count: expectedSize)
        let written = destination.withUnsafeMutableBytes { dst -> Int in
            data.withUnsafeBytes { src -> Int in
                guard let dstBase = dst.baseAddress?.assumingMemoryBound(to: UInt8.self),
                      let srcBase = src.baseAddress?.assumingMemoryBound(to: UInt8.self)
                else { return 0 }
                return compression_decode_buffer(
                    dstBase, expectedSize, srcBase, data.count, nil, COMPRESSION_ZLIB)
            }
        }
        guard written == expectedSize else { return nil }
        return destination
    }
}

// MARK: - Sheet XML parsing

private final class SharedStringsParser: NSObject, XMLParserDelegate {
    private var strings: [String] = []
    private var current: String?
    private var inText = false

    static func parse(_ data: Data) -> [String] {
        let delegate = SharedStringsParser()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        parser.parse()
        return delegate.strings
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?,
                attributes attributeDict: [String: String]) {
        if elementName == "si" { current = "" }
        if elementName == "t" { inText = true }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inText { current? += string }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?) {
        if elementName == "t" { inText = false }
        if elementName == "si" {
            strings.append(current ?? "")
            current = nil
        }
    }
}

private final class SheetParser: NSObject, XMLParserDelegate {
    private let sharedStrings: [String]
    private var rows: [[String]] = []
    private var currentRow: [String] = []
    private var cellType: String?
    private var cellColumn = 0
    private var cellValue = ""
    private var inValue = false

    private init(sharedStrings: [String]) { self.sharedStrings = sharedStrings }

    static func parse(_ data: Data, sharedStrings: [String]) -> [[String]] {
        let delegate = SheetParser(sharedStrings: sharedStrings)
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        parser.parse()
        return delegate.rows
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?,
                attributes attributeDict: [String: String]) {
        switch elementName {
        case "row":
            currentRow = []
        case "c":
            cellType = attributeDict["t"]
            cellColumn = Self.columnIndex(fromRef: attributeDict["r"] ?? "")
            cellValue = ""
        case "v", "t":
            inValue = true
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inValue { cellValue += string }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?) {
        switch elementName {
        case "v", "t":
            inValue = false
        case "c":
            var value = cellValue
            if cellType == "s", let idx = Int(cellValue), idx < sharedStrings.count {
                value = sharedStrings[idx]
            }
            while currentRow.count <= cellColumn { currentRow.append("") }
            currentRow[cellColumn] = value
        case "row":
            rows.append(currentRow)
        default:
            break
        }
    }

    /// "B12" -> 1, "AA3" -> 26.
    private static func columnIndex(fromRef ref: String) -> Int {
        var column = 0
        for ch in ref {
            guard let ascii = ch.asciiValue, (65...90).contains(ascii) else { break }
            column = column * 26 + Int(ascii - 64)
        }
        return max(0, column - 1)
    }
}
