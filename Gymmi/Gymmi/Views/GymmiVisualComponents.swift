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

/// Clean vector anatomical mannequin (front & back) with muscle group outlines.
struct AnatomicalMannequinView: View {
    let isFront: Bool
    let trained: Set<GymmiMuscleGroup>

    private func drawMuscle(_ context: inout GraphicsContext, path: Path, group: GymmiMuscleGroup) {
        let isHit = trained.contains(group)
        if isHit {
            context.fill(path, with: .color(GymmiTheme.bronze.opacity(0.62)))
        } else {
            context.fill(path, with: .color(GymmiTheme.textPrimary.opacity(0.03)))
        }
        context.stroke(path, with: .color(GymmiTheme.textPrimary.opacity(isHit ? 0.80 : 0.42)), lineWidth: isHit ? 1.3 : 1.0)
    }

    private func drawOutline(_ context: inout GraphicsContext, path: Path) {
        context.fill(path, with: .color(GymmiTheme.textPrimary.opacity(0.025)))
        context.stroke(path, with: .color(GymmiTheme.textPrimary.opacity(0.42)), lineWidth: 1.0)
    }

    /// Maps normalized coordinates (0..100 x 0..240) to the Canvas rect.
    private func scaled(_ path: Path, in size: CGSize) -> Path {
        let scale = min(size.width / 100.0, size.height / 240.0)
        let dx = (size.width - 100.0 * scale) / 2.0
        let dy = (size.height - 240.0 * scale) / 2.0
        let transform = CGAffineTransform(translationX: dx, y: dy).scaledBy(x: scale, y: scale)
        return path.applying(transform)
    }

    private func mirrored(_ path: Path) -> Path {
        let flip = CGAffineTransform(translationX: 100, y: 0).scaledBy(x: -1, y: 1)
        return path.applying(flip)
    }

    var body: some View {
        Canvas { context, size in
            // Head
            let head = Path(ellipseIn: CGRect(x: 41, y: 6, width: 18, height: 22))
            drawOutline(&context, path: scaled(head, in: size))

            // Neck
            var neck = Path()
            neck.move(to: CGPoint(x: 45, y: 27))
            neck.addLine(to: CGPoint(x: 55, y: 27))
            neck.addLine(to: CGPoint(x: 57, y: 36))
            neck.addLine(to: CGPoint(x: 43, y: 36))
            neck.closeSubpath()
            drawOutline(&context, path: scaled(neck, in: size))

            if isFront {
                drawFront(&context, in: size)
            } else {
                drawBack(&context, in: size)
            }
        }
    }

    private func drawFront(_ context: inout GraphicsContext, in size: CGSize) {
        // Chest (left + right pecs)
        var pec = Path()
        pec.move(to: CGPoint(x: 49.5, y: 40))
        pec.addLine(to: CGPoint(x: 34, y: 38))
        pec.addQuadCurve(to: CGPoint(x: 32, y: 54), control: CGPoint(x: 30, y: 46))
        pec.addQuadCurve(to: CGPoint(x: 49.5, y: 56), control: CGPoint(x: 42, y: 58))
        pec.closeSubpath()
        drawMuscle(&context, path: scaled(pec, in: size), group: .chest)
        drawMuscle(&context, path: scaled(mirrored(pec), in: size), group: .chest)

        // Shoulders (delts)
        var delt = Path()
        delt.move(to: CGPoint(x: 34, y: 38))
        delt.addQuadCurve(to: CGPoint(x: 24, y: 49), control: CGPoint(x: 25, y: 40))
        delt.addLine(to: CGPoint(x: 26, y: 59))
        delt.addQuadCurve(to: CGPoint(x: 32, y: 53), control: CGPoint(x: 32, y: 55))
        delt.closeSubpath()
        drawMuscle(&context, path: scaled(delt, in: size), group: .shoulders)
        drawMuscle(&context, path: scaled(mirrored(delt), in: size), group: .shoulders)

        // Biceps
        var bicep = Path()
        bicep.move(to: CGPoint(x: 25, y: 59))
        bicep.addLine(to: CGPoint(x: 31, y: 55))
        bicep.addQuadCurve(to: CGPoint(x: 27, y: 79), control: CGPoint(x: 32, y: 68))
        bicep.addLine(to: CGPoint(x: 22, y: 78))
        bicep.addQuadCurve(to: CGPoint(x: 25, y: 59), control: CGPoint(x: 21, y: 68))
        bicep.closeSubpath()
        drawMuscle(&context, path: scaled(bicep, in: size), group: .biceps)
        drawMuscle(&context, path: scaled(mirrored(bicep), in: size), group: .biceps)

        // Forearms
        var forearm = Path()
        forearm.move(to: CGPoint(x: 22, y: 79))
        forearm.addLine(to: CGPoint(x: 27, y: 80))
        forearm.addLine(to: CGPoint(x: 20, y: 108))
        forearm.addLine(to: CGPoint(x: 15, y: 107))
        forearm.closeSubpath()
        drawOutline(&context, path: scaled(forearm, in: size))
        drawOutline(&context, path: scaled(mirrored(forearm), in: size))

        // Hands
        let hand = Path(ellipseIn: CGRect(x: 12, y: 107, width: 8, height: 12))
        drawOutline(&context, path: scaled(hand, in: size))
        drawOutline(&context, path: scaled(mirrored(hand), in: size))

        // Core / Abs (oblique shell + 6-pack blocks)
        var coreOutline = Path()
        coreOutline.move(to: CGPoint(x: 34, y: 56))
        coreOutline.addLine(to: CGPoint(x: 66, y: 56))
        coreOutline.addLine(to: CGPoint(x: 64, y: 94))
        coreOutline.addLine(to: CGPoint(x: 50, y: 102))
        coreOutline.addLine(to: CGPoint(x: 36, y: 94))
        coreOutline.closeSubpath()
        drawMuscle(&context, path: scaled(coreOutline, in: size), group: .core)

        for row in 0..<3 {
            let y = 59.0 + Double(row) * 11.0
            let abL = Path(roundedRect: CGRect(x: 43, y: y, width: 6, height: 9), cornerRadius: 2)
            let abR = Path(roundedRect: CGRect(x: 51, y: y, width: 6, height: 9), cornerRadius: 2)
            drawMuscle(&context, path: scaled(abL, in: size), group: .core)
            drawMuscle(&context, path: scaled(abR, in: size), group: .core)
        }

        // Quads
        var quad = Path()
        quad.move(to: CGPoint(x: 35, y: 95))
        quad.addQuadCurve(to: CGPoint(x: 49, y: 103), control: CGPoint(x: 42, y: 101))
        quad.addQuadCurve(to: CGPoint(x: 45, y: 156), control: CGPoint(x: 48, y: 132))
        quad.addQuadCurve(to: CGPoint(x: 36, y: 156), control: CGPoint(x: 40, y: 159))
        quad.addQuadCurve(to: CGPoint(x: 35, y: 95), control: CGPoint(x: 29, y: 124))
        quad.closeSubpath()
        drawMuscle(&context, path: scaled(quad, in: size), group: .quads)
        drawMuscle(&context, path: scaled(mirrored(quad), in: size), group: .quads)

        // Shins / Tibialis
        var shin = Path()
        shin.move(to: CGPoint(x: 36, y: 159))
        shin.addLine(to: CGPoint(x: 45, y: 159))
        shin.addQuadCurve(to: CGPoint(x: 43, y: 210), control: CGPoint(x: 46, y: 186))
        shin.addLine(to: CGPoint(x: 38, y: 210))
        shin.addQuadCurve(to: CGPoint(x: 36, y: 159), control: CGPoint(x: 33, y: 184))
        shin.closeSubpath()
        drawMuscle(&context, path: scaled(shin, in: size), group: .tibialis)
        drawMuscle(&context, path: scaled(mirrored(shin), in: size), group: .tibialis)

        // Feet
        var foot = Path()
        foot.move(to: CGPoint(x: 37, y: 211))
        foot.addLine(to: CGPoint(x: 44, y: 211))
        foot.addLine(to: CGPoint(x: 43, y: 224))
        foot.addLine(to: CGPoint(x: 32, y: 224))
        foot.closeSubpath()
        drawOutline(&context, path: scaled(foot, in: size))
        drawOutline(&context, path: scaled(mirrored(foot), in: size))
    }

    private func drawBack(_ context: inout GraphicsContext, in size: CGSize) {
        // Upper back & Lats
        var upperBack = Path()
        upperBack.move(to: CGPoint(x: 43, y: 36))
        upperBack.addLine(to: CGPoint(x: 57, y: 36))
        upperBack.addLine(to: CGPoint(x: 68, y: 40))
        upperBack.addQuadCurve(to: CGPoint(x: 63, y: 88), control: CGPoint(x: 69, y: 65))
        upperBack.addLine(to: CGPoint(x: 50, y: 94))
        upperBack.addLine(to: CGPoint(x: 37, y: 88))
        upperBack.addQuadCurve(to: CGPoint(x: 32, y: 40), control: CGPoint(x: 31, y: 65))
        upperBack.closeSubpath()
        drawMuscle(&context, path: scaled(upperBack, in: size), group: .back)

        // Trap V-line detail
        var trap = Path()
        trap.move(to: CGPoint(x: 44, y: 36))
        trap.addLine(to: CGPoint(x: 56, y: 36))
        trap.addLine(to: CGPoint(x: 50, y: 68))
        trap.closeSubpath()
        context.stroke(scaled(trap, in: size), with: .color(GymmiTheme.textPrimary.opacity(0.32)), lineWidth: 0.9)

        // Rear delts / Shoulders
        var delt = Path()
        delt.move(to: CGPoint(x: 33, y: 38))
        delt.addQuadCurve(to: CGPoint(x: 24, y: 50), control: CGPoint(x: 25, y: 40))
        delt.addLine(to: CGPoint(x: 26, y: 60))
        delt.addLine(to: CGPoint(x: 32, y: 53))
        delt.closeSubpath()
        drawMuscle(&context, path: scaled(delt, in: size), group: .shoulders)
        drawMuscle(&context, path: scaled(mirrored(delt), in: size), group: .shoulders)

        // Triceps
        var tricep = Path()
        tricep.move(to: CGPoint(x: 25, y: 60))
        tricep.addLine(to: CGPoint(x: 31, y: 55))
        tricep.addQuadCurve(to: CGPoint(x: 27, y: 79), control: CGPoint(x: 32, y: 69))
        tricep.addLine(to: CGPoint(x: 22, y: 78))
        tricep.addQuadCurve(to: CGPoint(x: 25, y: 60), control: CGPoint(x: 21, y: 69))
        tricep.closeSubpath()
        drawMuscle(&context, path: scaled(tricep, in: size), group: .triceps)
        drawMuscle(&context, path: scaled(mirrored(tricep), in: size), group: .triceps)

        // Forearms & Hands
        var forearm = Path()
        forearm.move(to: CGPoint(x: 22, y: 79))
        forearm.addLine(to: CGPoint(x: 27, y: 80))
        forearm.addLine(to: CGPoint(x: 20, y: 108))
        forearm.addLine(to: CGPoint(x: 15, y: 107))
        forearm.closeSubpath()
        drawOutline(&context, path: scaled(forearm, in: size))
        drawOutline(&context, path: scaled(mirrored(forearm), in: size))

        let hand = Path(ellipseIn: CGRect(x: 12, y: 107, width: 8, height: 12))
        drawOutline(&context, path: scaled(hand, in: size))
        drawOutline(&context, path: scaled(mirrored(hand), in: size))

        // Glutes
        var glute = Path()
        glute.move(to: CGPoint(x: 49.5, y: 94))
        glute.addLine(to: CGPoint(x: 36, y: 89))
        glute.addQuadCurve(to: CGPoint(x: 33, y: 112), control: CGPoint(x: 31, y: 102))
        glute.addQuadCurve(to: CGPoint(x: 49.5, y: 114), control: CGPoint(x: 42, y: 119))
        glute.closeSubpath()
        drawMuscle(&context, path: scaled(glute, in: size), group: .glutes)
        drawMuscle(&context, path: scaled(mirrored(glute), in: size), group: .glutes)

        // Hamstrings
        var ham = Path()
        ham.move(to: CGPoint(x: 33, y: 113))
        ham.addQuadCurve(to: CGPoint(x: 48.5, y: 115), control: CGPoint(x: 41, y: 119))
        ham.addQuadCurve(to: CGPoint(x: 45, y: 156), control: CGPoint(x: 48, y: 136))
        ham.addLine(to: CGPoint(x: 36, y: 156))
        ham.addQuadCurve(to: CGPoint(x: 33, y: 113), control: CGPoint(x: 31, y: 134))
        ham.closeSubpath()
        drawMuscle(&context, path: scaled(ham, in: size), group: .hamstrings)
        drawMuscle(&context, path: scaled(mirrored(ham), in: size), group: .hamstrings)

        // Calves
        var calf = Path()
        calf.move(to: CGPoint(x: 36, y: 159))
        calf.addLine(to: CGPoint(x: 45, y: 159))
        calf.addQuadCurve(to: CGPoint(x: 43, y: 210), control: CGPoint(x: 47, y: 180))
        calf.addLine(to: CGPoint(x: 38, y: 210))
        calf.addQuadCurve(to: CGPoint(x: 36, y: 159), control: CGPoint(x: 32, y: 178))
        calf.closeSubpath()
        drawMuscle(&context, path: scaled(calf, in: size), group: .calves)
        drawMuscle(&context, path: scaled(mirrored(calf), in: size), group: .calves)

        // Feet
        var foot = Path()
        foot.move(to: CGPoint(x: 37, y: 211))
        foot.addLine(to: CGPoint(x: 44, y: 211))
        foot.addLine(to: CGPoint(x: 43, y: 224))
        foot.addLine(to: CGPoint(x: 32, y: 224))
        foot.closeSubpath()
        drawOutline(&context, path: scaled(foot, in: size))
        drawOutline(&context, path: scaled(mirrored(foot), in: size))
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
