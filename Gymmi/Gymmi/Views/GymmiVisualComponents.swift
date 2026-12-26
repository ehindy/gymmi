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
            if hasStrength {
                Circle().fill(Color.white.opacity(0.92))
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.system(size: size * 0.44, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.85))
            } else if hasCardio {
                Circle().fill(Color(red: 0x8F / 255, green: 0xB8 / 255, blue: 0x4E / 255))
                Image(systemName: "figure.walk")
                    .font(.system(size: size * 0.44, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.85))
            } else {
                Circle().fill(isToday ? GymmiTheme.textPrimary.opacity(0.18) : GymmiTheme.textPrimary.opacity(0.06))
                Text("\(dayNumber)")
                    .font(.system(size: size * 0.36, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(isToday ? GymmiTheme.textPrimary : GymmiTheme.textSecondary)
            }
            if isToday {
                Circle().stroke(GymmiTheme.bronze, lineWidth: 2)
            }
        }
        .frame(width: size, height: size)
    }
}

struct MuscleSilhouetteCard: View {
    let trainedMuscles: [GymmiMuscleGroup]
    let preferHebrew: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Text("Primary Muscles")
                    .font(.subheadline.bold())
                    .foregroundStyle(GymmiTheme.textPrimary)
                Spacer()
                if !trainedMuscles.isEmpty {
                    Text("\(trainedMuscles.count)")
                        .font(.caption.bold())
                        .foregroundStyle(GymmiTheme.bronze)
                }
            }

            if !trainedMuscles.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(trainedMuscles, id: \.self) { muscle in
                            Text(muscle.displayName)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(GymmiTheme.textPrimary)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 5)
                                .background(GymmiTheme.bronze.opacity(0.22))
                                .clipShape(Capsule())
                        }
                    }
                }
            }

            HStack(spacing: 16) {
                AnatomicalMannequinView(isFront: true, trained: Set(trainedMuscles))
                    .frame(maxWidth: .infinity)
                    .frame(height: 290)
                AnatomicalMannequinView(isFront: false, trained: Set(trainedMuscles))
                    .frame(maxWidth: .infinity)
                    .frame(height: 290)
            }
        }
        .gymmiCard()
    }
}

/// Layered body diagram: outline + one image layer per muscle group,
/// each layer tinted by that muscle's recovery colour (green fresh -> red
/// recovering), or brand blue when only a trained set is known.
struct AnatomicalMannequinView: View {
    let isFront: Bool
    let trained: Set<GymmiMuscleGroup>
    var recoveryFractions: [GymmiMuscleGroup: Double] = [:]

    private var layers: [(file: String, group: GymmiMuscleGroup?)] {
        if isFront {
            return [("front-chest", .chest), ("front-shoulders", .shoulders),
                    ("front-biceps", .biceps), ("front-forearms", nil),
                    ("front-abs", .core), ("front-obliques", .core),
                    ("front-quads", .quads), ("front-calves", .calves)]
        }
        return [("rear-traps", .back), ("rear-lats", .back),
                ("rear-lowerback", .back), ("rear-shoulders", .shoulders),
                ("rear-triceps", .triceps), ("rear-forearms", nil),
                ("rear-glutes", .glutes), ("rear-hamstrings", .hamstrings),
                ("rear-calves", .calves)]
    }

    private func tint(for group: GymmiMuscleGroup?) -> Color {
        guard let group else { return Color(red: 0x8E/255, green: 0x8E/255, blue: 0x93/255) }
        if let fraction = recoveryFractions[group] {
            return GymmiTheme.recoveryColor(fraction)
        }
        return trained.contains(group) ? GymmiTheme.brandBlue : Color(red: 0x8E/255, green: 0x8E/255, blue: 0x93/255)
    }

    private func layerImage(_ name: String) -> Image? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "png",
                                        subdirectory: "BodyDiagram"),
              let ui = UIImage(contentsOfFile: url.path) else { return nil }
        return Image(uiImage: ui)
    }

    var body: some View {
        ZStack {
            if let outline = layerImage(isFront ? "base-front" : "base-rear") {
                outline.renderingMode(.template).resizable().scaledToFit()
                    .foregroundStyle(Color(red: 0x8E/255, green: 0x8E/255, blue: 0x93/255))
            }
            ForEach(layers, id: \.file) { layer in
                if let image = layerImage(layer.file) {
                    image.renderingMode(.template).resizable().scaledToFit()
                        .foregroundStyle(tint(for: layer.group))
                }
            }
        }
        .accessibilityLabel(isFront ? "Front body diagram" : "Back body diagram")
    }
}

struct MuscleRadarChart: View {
    let entries: [(label: String, value: Double)]

    private var maxValue: Double { max(1, entries.map(\.value).max() ?? 1) }

    private func point(index: Int, count: Int, center: CGPoint, distance: CGFloat) -> CGPoint {
        let angle = (Double(index) / Double(count)) * 2.0 * .pi - (.pi / 2.0)
        return CGPoint(
            x: center.x + CGFloat(Darwin.cos(angle)) * distance,
            y: center.y + CGFloat(Darwin.sin(angle)) * distance
        )
    }

    private func radarPath(center: CGPoint, radius: CGFloat, count: Int) -> Path {
        var path = Path()
        for (idx, item) in entries.enumerated() {
            let ratio = max(0.08, item.value / maxValue)
            let pt = point(index: idx, count: count, center: center, distance: CGFloat(ratio) * radius)
            if idx == 0 {
                path.move(to: pt)
            } else {
                path.addLine(to: pt)
            }
        }
        path.closeSubpath()
        return path
    }

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let radius = size * 0.34
            let count = max(3, entries.count)
            let polygon = radarPath(center: center, radius: radius, count: count)

            ZStack {
                ForEach([0.25, 0.5, 0.75, 1.0], id: \.self) { ring in
                    Circle()
                        .stroke(GymmiTheme.textPrimary.opacity(0.09), lineWidth: 1)
                        .frame(width: radius * 2 * ring, height: radius * 2 * ring)
                }

                polygon.fill(GymmiTheme.bronze.opacity(0.28))
                polygon.stroke(GymmiTheme.bronze, lineWidth: 2)

                ForEach(Array(entries.enumerated()), id: \.offset) { idx, item in
                    let pt = point(index: idx, count: count, center: center, distance: radius + 34)
                    VStack(spacing: 1) {
                        Text(item.label).font(.caption.bold()).foregroundStyle(GymmiTheme.textPrimary)
                        Text("\(Int(item.value))").font(.caption2.monospacedDigit()).foregroundStyle(GymmiTheme.bronze)
                    }
                    .position(pt)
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
