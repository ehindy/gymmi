import SwiftUI

struct MuscleRecoveryGauge: View {
    let status: MuscleRecoveryStatus
    let preferHebrew: Bool

    private let startAngle: Angle = .degrees(140)
    private let sweepFraction: Double = 260.0 / 360.0

    private var tint: Color { GymmiTheme.recoveryColor(status.recoveryFraction) }

    private var statusText: String {
        if status.recoveryFraction >= 0.99 {
            return preferHebrew ? "התאושש מלא" : "Recovered"
        }
        let days = status.daysToRecover
        if preferHebrew { return days == 1 ? "יום להתאוששות" : "\(days) ימים להתאוששות" }
        return days == 1 ? "1 day to recovery" : "\(days) days to recovery"
    }

    private var lastHitText: String {
        guard let last = status.lastTrainedAt else {
            return preferHebrew ? "קבוצת שריר רעננה" : "Fresh Muscle Group"
        }
        let days = max(0, Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: last), to: Calendar.current.startOfDay(for: Date())).day ?? 0)
        if days == 0 { return preferHebrew ? "אומן היום" : "Last hit today" }
        if preferHebrew { return days == 1 ? "אומן אתמול" : "אומן לפני \(days) ימים" }
        return days == 1 ? "Last hit 1 day ago" : "Last hit \(days) days ago"
    }

    var body: some View {
        ZStack {
            Circle()
                .trim(from: 0, to: sweepFraction)
                .stroke(GymmiTheme.textPrimary.opacity(0.10), style: StrokeStyle(lineWidth: 22, lineCap: .round))
                .rotationEffect(startAngle)

            Circle()
                .trim(from: 0, to: sweepFraction * max(0.04, status.recoveryFraction))
                .stroke(
                    LinearGradient(colors: [tint.opacity(0.85), tint], startPoint: .bottomLeading, endPoint: .topTrailing),
                    style: StrokeStyle(lineWidth: 22, lineCap: .round)
                )
                .rotationEffect(startAngle)
                .animation(.easeOut(duration: 0.4), value: status.recoveryFraction)

            VStack(spacing: 4) {
                Text(preferHebrew ? status.muscle.hebrewName : status.muscle.displayName)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(GymmiTheme.textPrimary)
                Text("\(status.percentage)%")
                    .font(.system(size: 54, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(GymmiTheme.textPrimary)
                Text(statusText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(tint)
                Text(lastHitText)
                    .font(.subheadline)
                    .foregroundStyle(GymmiTheme.textSecondary)
                    .padding(.top, 10)
            }
            .multilineTextAlignment(.center)
        }
        .frame(width: 268, height: 268)
    }
}

struct CalendarDayBadge: View {
    let dayNumber: Int
    let workouts: [Workout]
    let isToday: Bool
    var size: CGFloat = 42

    private var hasStrength: Bool { workouts.contains { $0.kind == .strength } }
    private var hasCardio: Bool { workouts.contains { $0.kind == .cardio } }

    var body: some View {
        ZStack {
            // Calendar colours from the WorkoutTab catalog:
            // internal workout blue, external/cardio purple, missed red.
            if hasStrength {
                Circle().fill(GymmiTheme.calendarInternal)
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.system(size: size * 0.44, weight: .bold))
                    .foregroundStyle(Color.white)
            } else if hasCardio {
                Circle().fill(GymmiTheme.calendarExternal)
                Image(systemName: "figure.hiking")
                    .font(.system(size: size * 0.44, weight: .bold))
                    .foregroundStyle(Color.white)
            } else {
                Circle().fill(isToday ? GymmiTheme.textPrimary.opacity(0.14) : GymmiTheme.textPrimary.opacity(0.05))
                Text("\(dayNumber)")
                    .font(.system(size: size * 0.36, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(isToday ? GymmiTheme.textPrimary : GymmiTheme.textSecondary)
            }
            if isToday {
                Circle().stroke(GymmiTheme.brandBlue, lineWidth: 2)
            }
        }
        .frame(width: size, height: size)
    }
}

struct MuscleSilhouetteCard: View {
    let trainedMuscles: [GymmiMuscleGroup]
    let preferHebrew: Bool

    private func muscleColor(_ group: GymmiMuscleGroup) -> Color {
        trainedMuscles.contains(group) ? GymmiTheme.brandBlue.opacity(0.85) : GymmiTheme.textPrimary.opacity(0.12)
    }

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text(preferHebrew ? "שרירים עיקריים" : "Primary")
                    .font(.subheadline.bold())
                    .foregroundStyle(GymmiTheme.textPrimary)
                ForEach(trainedMuscles.isEmpty ? [.core, .quads] : trainedMuscles, id: \.self) { muscle in
                    Text(preferHebrew ? muscle.hebrewName : muscle.displayName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(GymmiTheme.textPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(GymmiTheme.textPrimary.opacity(0.09))
                        .clipShape(Capsule())
                }
            }
            .frame(minWidth: 96, alignment: .leading)

            Spacer(minLength: 4)

            HStack(spacing: 18) {
                VStack(spacing: 4) {
                    Circle().fill(GymmiTheme.textPrimary.opacity(0.14)).frame(width: 24, height: 26)
                    HStack(spacing: 3) {
                        Capsule().fill(muscleColor(.shoulders)).frame(width: 11, height: 22)
                        VStack(spacing: 3) {
                            RoundedRectangle(cornerRadius: 6).fill(muscleColor(.chest)).frame(width: 40, height: 22)
                            RoundedRectangle(cornerRadius: 5).fill(muscleColor(.core)).frame(width: 30, height: 32)
                        }
                        Capsule().fill(muscleColor(.shoulders)).frame(width: 11, height: 22)
                    }
                    HStack(spacing: 5) {
                        Capsule().fill(muscleColor(.quads)).frame(width: 16, height: 48)
                        Capsule().fill(muscleColor(.quads)).frame(width: 16, height: 48)
                    }
                    HStack(spacing: 6) {
                        Capsule().fill(muscleColor(.tibialis)).frame(width: 12, height: 38)
                        Capsule().fill(muscleColor(.tibialis)).frame(width: 12, height: 38)
                    }
                }
                VStack(spacing: 4) {
                    Circle().fill(GymmiTheme.textPrimary.opacity(0.14)).frame(width: 24, height: 26)
                    HStack(spacing: 3) {
                        Capsule().fill(muscleColor(.triceps)).frame(width: 11, height: 24)
                        VStack(spacing: 3) {
                            RoundedRectangle(cornerRadius: 8).fill(muscleColor(.back)).frame(width: 40, height: 36)
                            RoundedRectangle(cornerRadius: 6).fill(muscleColor(.glutes)).frame(width: 38, height: 20)
                        }
                        Capsule().fill(muscleColor(.triceps)).frame(width: 11, height: 24)
                    }
                    HStack(spacing: 5) {
                        Capsule().fill(muscleColor(.hamstrings)).frame(width: 16, height: 48)
                        Capsule().fill(muscleColor(.hamstrings)).frame(width: 16, height: 48)
                    }
                    HStack(spacing: 6) {
                        Capsule().fill(muscleColor(.calves)).frame(width: 12, height: 38)
                        Capsule().fill(muscleColor(.calves)).frame(width: 12, height: 38)
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .gymmiCard()
    }
}

struct MuscleRadarChart: View {
    let entries: [(label: String, value: Double)]

    private var maxValue: Double { max(1, entries.map(\.value).max() ?? 1) }

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let radius = size * 0.34
            let count = max(3, entries.count)

            ZStack {
                ForEach([0.25, 0.5, 0.75, 1.0], id: \.self) { ring in
                    Circle()
                        .stroke(GymmiTheme.textPrimary.opacity(0.09), lineWidth: 1)
                        .frame(width: radius * 2 * ring, height: radius * 2 * ring)
                }

                Path { path in
                    for (idx, item) in entries.enumerated() {
                        let angle = (Double(idx) / Double(count)) * 2 * .pi - (.pi / 2)
                        let r = max(0.08, item.value / maxValue) * radius
                        let pt = CGPoint(x: center.x + CGFloat(Darwin.cos(angle)) * r, y: center.y + CGFloat(Darwin.sin(angle)) * r)
                        if idx == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                    }
                    path.closeSubpath()
                }
                .fill(GymmiTheme.bronze.opacity(0.28))

                Path { path in
                    for (idx, item) in entries.enumerated() {
                        let angle = (Double(idx) / Double(count)) * 2 * .pi - (.pi / 2)
                        let r = max(0.08, item.value / maxValue) * radius
                        let pt = CGPoint(x: center.x + CGFloat(Darwin.cos(angle)) * r, y: center.y + CGFloat(Darwin.sin(angle)) * r)
                        if idx == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                    }
                    path.closeSubpath()
                }
                .stroke(GymmiTheme.bronze, lineWidth: 2)

                ForEach(Array(entries.enumerated()), id: \.offset) { idx, item in
                    let angle = (Double(idx) / Double(count)) * 2 * .pi - (.pi / 2)
                    let labelR = radius + 34
                    VStack(spacing: 1) {
                        Text(item.label).font(.caption.bold()).foregroundStyle(GymmiTheme.textPrimary)
                        Text("\(Int(item.value))").font(.caption2.monospacedDigit()).foregroundStyle(GymmiTheme.bronze)
                    }
                    .position(x: center.x + CGFloat(Darwin.cos(angle)) * labelR, y: center.y + CGFloat(Darwin.sin(angle)) * labelR)
                }
            }
        }
        .frame(height: 260)
    }
}

/// Bundled exercise thumbnail (<slug>-thumbnail.jpg in the
/// Thumbnails folder reference; 580 of 585 exercises have one).
struct ExerciseThumbnailView: View {
    let slug: String
    var size: CGFloat = 52
    var fillContainer: Bool = false
    var cornerRadius: CGFloat? = nil

    private static let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 180
        return c
    }()

    private var image: UIImage? {
        let key = slug as NSString
        if let cached = Self.cache.object(forKey: key) { return cached }
        guard let path = Bundle.main.path(
            forResource: "\(slug)-thumbnail", ofType: "jpg",
            inDirectory: "Thumbnails"),
              let loaded = UIImage(contentsOfFile: path) else { return nil }
        Self.cache.setObject(loaded, forKey: key)
        return loaded
    }

    var body: some View {
        let radius = cornerRadius ?? (fillContainer ? 18 : size * 0.22)
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    GymmiTheme.surfaceElevated
                    Image(systemName: "dumbbell.fill")
                        .font(fillContainer ? .system(size: 40, weight: .semibold) : .body)
                        .foregroundStyle(GymmiTheme.textTertiary)
                }
            }
        }
        .frame(
            minWidth: fillContainer ? 0 : size,
            maxWidth: fillContainer ? .infinity : size,
            minHeight: fillContainer ? 0 : size,
            maxHeight: fillContainer ? .infinity : size
        )
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}
