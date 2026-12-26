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

/// Detailed vector anatomical mannequin (front & back) with realistic body proportions and muscle outlines.
struct AnatomicalMannequinView: View {
    let isFront: Bool
    let trained: Set<GymmiMuscleGroup>

    private func drawMuscle(_ context: inout GraphicsContext, path: Path, group: GymmiMuscleGroup, lineWidth: CGFloat = 0.95) {
        let isHit = trained.contains(group)
        context.fill(
            path,
            with: .color(isHit ? GymmiTheme.bronze.opacity(0.65) : GymmiTheme.textPrimary.opacity(0.025))
        )
        context.stroke(
            path,
            with: .color(GymmiTheme.textPrimary.opacity(isHit ? 0.85 : 0.42)),
            style: StrokeStyle(lineWidth: isHit ? lineWidth + 0.25 : lineWidth, lineCap: .round, lineJoin: .round)
        )
    }

    private func drawOutline(_ context: inout GraphicsContext, path: Path, lineWidth: CGFloat = 0.95) {
        context.fill(path, with: .color(GymmiTheme.textPrimary.opacity(0.02)))
        context.stroke(
            path,
            with: .color(GymmiTheme.textPrimary.opacity(0.40)),
            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
        )
    }

    private func drawDetail(_ context: inout GraphicsContext, path: Path) {
        context.stroke(
            path,
            with: .color(GymmiTheme.textPrimary.opacity(0.28)),
            style: StrokeStyle(lineWidth: 0.7, lineCap: .round, lineJoin: .round)
        )
    }

    /// Maps normalized coordinates (0..120 x 0..290) to the Canvas rect.
    private func scaled(_ path: Path, in size: CGSize) -> Path {
        let w = 120.0
        let h = 290.0
        let scale = min(size.width / w, size.height / h)
        let dx = (size.width - w * scale) / 2.0
        let dy = (size.height - h * scale) / 2.0
        let transform = CGAffineTransform(translationX: dx, y: dy).scaledBy(x: scale, y: scale)
        return path.applying(transform)
    }

    private func mirrored(_ path: Path) -> Path {
        path.applying(CGAffineTransform(translationX: 120, y: 0).scaledBy(x: -1, y: 1))
    }

    var body: some View {
        Canvas { context, size in
            // Ears
            let ear = Path(ellipseIn: CGRect(x: 49, y: 20, width: 3.5, height: 8))
            drawOutline(&context, path: scaled(ear, in: size))
            drawOutline(&context, path: scaled(mirrored(ear), in: size))

            // Head (anatomical taper)
            var head = Path()
            head.move(to: CGPoint(x: 60, y: 6))
            head.addCurve(to: CGPoint(x: 70, y: 20), control1: CGPoint(x: 67, y: 6), control2: CGPoint(x: 70, y: 12))
            head.addCurve(to: CGPoint(x: 60, y: 36), control1: CGPoint(x: 70, y: 30), control2: CGPoint(x: 65, y: 36))
            head.addCurve(to: CGPoint(x: 50, y: 20), control1: CGPoint(x: 55, y: 36), control2: CGPoint(x: 50, y: 30))
            head.addCurve(to: CGPoint(x: 60, y: 6), control1: CGPoint(x: 50, y: 12), control2: CGPoint(x: 53, y: 6))
            head.closeSubpath()
            drawOutline(&context, path: scaled(head, in: size))

            // Neck
            var neck = Path()
            neck.move(to: CGPoint(x: 53.5, y: 33))
            neck.addLine(to: CGPoint(x: 66.5, y: 33))
            neck.addQuadCurve(to: CGPoint(x: 69, y: 45), control: CGPoint(x: 66.5, y: 40))
            neck.addLine(to: CGPoint(x: 60, y: 49))
            neck.addLine(to: CGPoint(x: 51, y: 45))
            neck.addQuadCurve(to: CGPoint(x: 53.5, y: 33), control: CGPoint(x: 53.5, y: 40))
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
        // Neck SCM lines
        var scm = Path()
        scm.move(to: CGPoint(x: 54, y: 35))
        scm.addQuadCurve(to: CGPoint(x: 59, y: 48), control: CGPoint(x: 55.5, y: 42))
        drawDetail(&context, path: scaled(scm, in: size))
        drawDetail(&context, path: scaled(mirrored(scm), in: size))

        // Traps (front slope)
        var trap = Path()
        trap.move(to: CGPoint(x: 52, y: 42))
        trap.addQuadCurve(to: CGPoint(x: 38, y: 49), control: CGPoint(x: 45, y: 44))
        trap.addLine(to: CGPoint(x: 51, y: 46))
        trap.closeSubpath()
        drawMuscle(&context, path: scaled(trap, in: size), group: .back, lineWidth: 0.85)
        drawMuscle(&context, path: scaled(mirrored(trap), in: size), group: .back, lineWidth: 0.85)

        // Pectorals (sculpted)
        var pec = Path()
        pec.move(to: CGPoint(x: 59.3, y: 50))
        pec.addQuadCurve(to: CGPoint(x: 38, y: 49.5), control: CGPoint(x: 48, y: 47))
        pec.addQuadCurve(to: CGPoint(x: 36, y: 66), control: CGPoint(x: 33, y: 57))
        pec.addQuadCurve(to: CGPoint(x: 59.3, y: 67.5), control: CGPoint(x: 49, y: 71))
        pec.closeSubpath()
        drawMuscle(&context, path: scaled(pec, in: size), group: .chest)
        drawMuscle(&context, path: scaled(mirrored(pec), in: size), group: .chest)

        // Front Delts (rounded cap)
        var delt = Path()
        delt.move(to: CGPoint(x: 38, y: 49.5))
        delt.addCurve(to: CGPoint(x: 26.5, y: 63), control1: CGPoint(x: 29, y: 51), control2: CGPoint(x: 26, y: 56))
        delt.addQuadCurve(to: CGPoint(x: 28, y: 73), control: CGPoint(x: 26.5, y: 69))
        delt.addQuadCurve(to: CGPoint(x: 36, y: 66), control: CGPoint(x: 34, y: 68))
        delt.closeSubpath()
        drawMuscle(&context, path: scaled(delt, in: size), group: .shoulders)
        drawMuscle(&context, path: scaled(mirrored(delt), in: size), group: .shoulders)

        // Biceps
        var bicep = Path()
        bicep.move(to: CGPoint(x: 27, y: 72))
        bicep.addQuadCurve(to: CGPoint(x: 35, y: 67), control: CGPoint(x: 32, y: 69))
        bicep.addCurve(to: CGPoint(x: 30, y: 97), control1: CGPoint(x: 37, y: 78), control2: CGPoint(x: 34, y: 89))
        bicep.addQuadCurve(to: CGPoint(x: 24, y: 95), control: CGPoint(x: 27, y: 98))
        bicep.addCurve(to: CGPoint(x: 27, y: 72), control1: CGPoint(x: 22.5, y: 86), control2: CGPoint(x: 24, y: 78))
        bicep.closeSubpath()
        drawMuscle(&context, path: scaled(bicep, in: size), group: .biceps)
        drawMuscle(&context, path: scaled(mirrored(bicep), in: size), group: .biceps)

        // Forearms (tapered)
        var forearm = Path()
        forearm.move(to: CGPoint(x: 24, y: 96))
        forearm.addQuadCurve(to: CGPoint(x: 30, y: 97), control: CGPoint(x: 27, y: 99))
        forearm.addCurve(to: CGPoint(x: 21, y: 132), control1: CGPoint(x: 31, y: 109), control2: CGPoint(x: 25, y: 122))
        forearm.addLine(to: CGPoint(x: 16.5, y: 131))
        forearm.addCurve(to: CGPoint(x: 24, y: 96), control1: CGPoint(x: 17, y: 117), control2: CGPoint(x: 20, y: 106))
        forearm.closeSubpath()
        drawOutline(&context, path: scaled(forearm, in: size))
        drawOutline(&context, path: scaled(mirrored(forearm), in: size))

        // Forearm muscle line
        var forearmLine = Path()
        forearmLine.move(to: CGPoint(x: 26, y: 101))
        forearmLine.addQuadCurve(to: CGPoint(x: 20, y: 126), control: CGPoint(x: 24, y: 113))
        drawDetail(&context, path: scaled(forearmLine, in: size))
        drawDetail(&context, path: scaled(mirrored(forearmLine), in: size))

        // Hands
        var hand = Path()
        hand.move(to: CGPoint(x: 16.5, y: 131))
        hand.addLine(to: CGPoint(x: 21, y: 132))
        hand.addQuadCurve(to: CGPoint(x: 22.5, y: 141), control: CGPoint(x: 23, y: 136))
        hand.addLine(to: CGPoint(x: 19, y: 147))
        hand.addQuadCurve(to: CGPoint(x: 14.5, y: 148), control: CGPoint(x: 17, y: 149))
        hand.addLine(to: CGPoint(x: 11.5, y: 141))
        hand.addQuadCurve(to: CGPoint(x: 16.5, y: 131), control: CGPoint(x: 12, y: 135))
        hand.closeSubpath()
        drawOutline(&context, path: scaled(hand, in: size))
        drawOutline(&context, path: scaled(mirrored(hand), in: size))

        // Obliques (side waist)
        var oblique = Path()
        oblique.move(to: CGPoint(x: 36, y: 67))
        oblique.addQuadCurve(to: CGPoint(x: 48, y: 70), control: CGPoint(x: 42, y: 70))
        oblique.addLine(to: CGPoint(x: 48.5, y: 116))
        oblique.addQuadCurve(to: CGPoint(x: 39, y: 112), control: CGPoint(x: 42, y: 112))
        oblique.addCurve(to: CGPoint(x: 36, y: 67), control1: CGPoint(x: 41, y: 97), control2: CGPoint(x: 35, y: 80))
        oblique.closeSubpath()
        drawMuscle(&context, path: scaled(oblique, in: size), group: .core)
        drawMuscle(&context, path: scaled(mirrored(oblique), in: size), group: .core)

        // Rectus Abdominis (6-pack + lower abs)
        let abRows: [(y: Double, h: Double, w: Double)] = [
            (70, 10, 9.5),
            (82, 10, 9.5),
            (94, 10, 9.0),
            (106, 12, 8.0)
        ]
        for row in abRows {
            let lx = 59.0 - row.w
            let abL = Path(roundedRect: CGRect(x: lx, y: row.y, width: row.w, height: row.h), cornerRadius: 3)
            let abR = Path(roundedRect: CGRect(x: 61.0, y: row.y, width: row.w, height: row.h), cornerRadius: 3)
            drawMuscle(&context, path: scaled(abL, in: size), group: .core, lineWidth: 0.85)
            drawMuscle(&context, path: scaled(abR, in: size), group: .core, lineWidth: 0.85)
        }

        // Pelvis V-line
        var pelvis = Path()
        pelvis.move(to: CGPoint(x: 40, y: 113))
        pelvis.addLine(to: CGPoint(x: 60, y: 127))
        pelvis.addLine(to: CGPoint(x: 80, y: 113))
        pelvis.addQuadCurve(to: CGPoint(x: 60, y: 120), control: CGPoint(x: 69, y: 119))
        pelvis.addQuadCurve(to: CGPoint(x: 40, y: 113), control: CGPoint(x: 51, y: 119))
        pelvis.closeSubpath()
        drawOutline(&context, path: scaled(pelvis, in: size))

        // Quads (outer sweep + teardrop)
        var quad = Path()
        quad.move(to: CGPoint(x: 39, y: 114))
        quad.addQuadCurve(to: CGPoint(x: 58, y: 127), control: CGPoint(x: 48, y: 121))
        quad.addCurve(to: CGPoint(x: 54, y: 184), control1: CGPoint(x: 60, y: 147), control2: CGPoint(x: 57, y: 168))
        quad.addQuadCurve(to: CGPoint(x: 43, y: 185), control: CGPoint(x: 48.5, y: 189))
        quad.addCurve(to: CGPoint(x: 39, y: 114), control1: CGPoint(x: 34, y: 162), control2: CGPoint(x: 32, y: 132))
        quad.closeSubpath()
        drawMuscle(&context, path: scaled(quad, in: size), group: .quads)
        drawMuscle(&context, path: scaled(mirrored(quad), in: size), group: .quads)

        // Quad separation lines
        var qLine = Path()
        qLine.move(to: CGPoint(x: 46, y: 125))
        qLine.addQuadCurve(to: CGPoint(x: 47, y: 179), control: CGPoint(x: 44, y: 152))
        drawDetail(&context, path: scaled(qLine, in: size))
        drawDetail(&context, path: scaled(mirrored(qLine), in: size))

        // Knees
        let knee = Path(ellipseIn: CGRect(x: 43.5, y: 186, width: 9.5, height: 11))
        drawOutline(&context, path: scaled(knee, in: size))
        drawOutline(&context, path: scaled(mirrored(knee), in: size))

        // Shins / Tibialis
        var shin = Path()
        shin.move(to: CGPoint(x: 43, y: 196))
        shin.addLine(to: CGPoint(x: 53.5, y: 196))
        shin.addCurve(to: CGPoint(x: 50, y: 256), control1: CGPoint(x: 56.5, y: 215), control2: CGPoint(x: 52.5, y: 238))
        shin.addLine(to: CGPoint(x: 44.5, y: 256))
        shin.addCurve(to: CGPoint(x: 43, y: 196), control1: CGPoint(x: 41, y: 236), control2: CGPoint(x: 39.5, y: 214))
        shin.closeSubpath()
        drawMuscle(&context, path: scaled(shin, in: size), group: .tibialis)
        drawMuscle(&context, path: scaled(mirrored(shin), in: size), group: .tibialis)

        // Shin crest line
        var shinLine = Path()
        shinLine.move(to: CGPoint(x: 48, y: 201))
        shinLine.addQuadCurve(to: CGPoint(x: 47, y: 250), control: CGPoint(x: 46, y: 224))
        drawDetail(&context, path: scaled(shinLine, in: size))
        drawDetail(&context, path: scaled(mirrored(shinLine), in: size))

        // Feet
        var foot = Path()
        foot.move(to: CGPoint(x: 44.5, y: 257))
        foot.addLine(to: CGPoint(x: 50, y: 257))
        foot.addQuadCurve(to: CGPoint(x: 51, y: 274), control: CGPoint(x: 52, y: 266))
        foot.addQuadCurve(to: CGPoint(x: 37, y: 274), control: CGPoint(x: 44, y: 276))
        foot.addQuadCurve(to: CGPoint(x: 44.5, y: 257), control: CGPoint(x: 40, y: 266))
        foot.closeSubpath()
        drawOutline(&context, path: scaled(foot, in: size))
        drawOutline(&context, path: scaled(mirrored(foot), in: size))
    }

    private func drawBack(_ context: inout GraphicsContext, in size: CGSize) {
        // Lats & Upper Back
        var lats = Path()
        lats.move(to: CGPoint(x: 52, y: 44))
        lats.addLine(to: CGPoint(x: 68, y: 44))
        lats.addLine(to: CGPoint(x: 82, y: 50))
        lats.addCurve(to: CGPoint(x: 78, y: 108), control1: CGPoint(x: 86, y: 71), control2: CGPoint(x: 80, y: 92))
        lats.addLine(to: CGPoint(x: 60, y: 114))
        lats.addLine(to: CGPoint(x: 42, y: 108))
        lats.addCurve(to: CGPoint(x: 38, y: 50), control1: CGPoint(x: 40, y: 92), control2: CGPoint(x: 34, y: 71))
        lats.closeSubpath()
        drawMuscle(&context, path: scaled(lats, in: size), group: .back)

        // Diamond / V-taper Trapezius inner line
        var trap = Path()
        trap.move(to: CGPoint(x: 53, y: 44))
        trap.addLine(to: CGPoint(x: 67, y: 44))
        trap.addLine(to: CGPoint(x: 73, y: 60))
        trap.addLine(to: CGPoint(x: 60, y: 88))
        trap.addLine(to: CGPoint(x: 47, y: 60))
        trap.closeSubpath()
        drawDetail(&context, path: scaled(trap, in: size))

        // Spine centerline
        var spine = Path()
        spine.move(to: CGPoint(x: 60, y: 44))
        spine.addLine(to: CGPoint(x: 60, y: 114))
        drawDetail(&context, path: scaled(spine, in: size))

        // Scapula wing curves
        var scap = Path()
        scap.move(to: CGPoint(x: 40, y: 66))
        scap.addQuadCurve(to: CGPoint(x: 56, y: 73), control: CGPoint(x: 48, y: 66))
        drawDetail(&context, path: scaled(scap, in: size))
        drawDetail(&context, path: scaled(mirrored(scap), in: size))

        // Rear Delts
        var delt = Path()
        delt.move(to: CGPoint(x: 38, y: 50))
        delt.addCurve(to: CGPoint(x: 26.5, y: 64), control1: CGPoint(x: 29, y: 51), control2: CGPoint(x: 26, y: 56))
        delt.addLine(to: CGPoint(x: 28, y: 73))
        delt.addQuadCurve(to: CGPoint(x: 36, y: 66), control: CGPoint(x: 34, y: 68))
        delt.closeSubpath()
        drawMuscle(&context, path: scaled(delt, in: size), group: .shoulders)
        drawMuscle(&context, path: scaled(mirrored(delt), in: size), group: .shoulders)

        // Triceps
        var tricep = Path()
        tricep.move(to: CGPoint(x: 27, y: 72))
        tricep.addQuadCurve(to: CGPoint(x: 35, y: 67), control: CGPoint(x: 32, y: 69))
        tricep.addCurve(to: CGPoint(x: 30, y: 97), control1: CGPoint(x: 37, y: 78), control2: CGPoint(x: 34, y: 89))
        tricep.addQuadCurve(to: CGPoint(x: 24, y: 95), control: CGPoint(x: 27, y: 98))
        tricep.addCurve(to: CGPoint(x: 27, y: 72), control1: CGPoint(x: 22.5, y: 86), control2: CGPoint(x: 24, y: 78))
        tricep.closeSubpath()
        drawMuscle(&context, path: scaled(tricep, in: size), group: .triceps)
        drawMuscle(&context, path: scaled(mirrored(tricep), in: size), group: .triceps)

        // Forearms & Hands
        var forearm = Path()
        forearm.move(to: CGPoint(x: 24, y: 96))
        forearm.addQuadCurve(to: CGPoint(x: 30, y: 97), control: CGPoint(x: 27, y: 99))
        forearm.addCurve(to: CGPoint(x: 21, y: 132), control1: CGPoint(x: 31, y: 109), control2: CGPoint(x: 25, y: 122))
        forearm.addLine(to: CGPoint(x: 16.5, y: 131))
        forearm.addCurve(to: CGPoint(x: 24, y: 96), control1: CGPoint(x: 17, y: 117), control2: CGPoint(x: 20, y: 106))
        forearm.closeSubpath()
        drawOutline(&context, path: scaled(forearm, in: size))
        drawOutline(&context, path: scaled(mirrored(forearm), in: size))

        var hand = Path()
        hand.move(to: CGPoint(x: 16.5, y: 131))
        hand.addLine(to: CGPoint(x: 21, y: 132))
        hand.addQuadCurve(to: CGPoint(x: 22.5, y: 141), control: CGPoint(x: 23, y: 136))
        hand.addLine(to: CGPoint(x: 19, y: 147))
        hand.addQuadCurve(to: CGPoint(x: 14.5, y: 148), control: CGPoint(x: 17, y: 149))
        hand.addLine(to: CGPoint(x: 11.5, y: 141))
        hand.addQuadCurve(to: CGPoint(x: 16.5, y: 131), control: CGPoint(x: 12, y: 135))
        hand.closeSubpath()
        drawOutline(&context, path: scaled(hand, in: size))
        drawOutline(&context, path: scaled(mirrored(hand), in: size))

        // Glutes (sculpted rounded curve)
        var glute = Path()
        glute.move(to: CGPoint(x: 59.3, y: 114))
        glute.addLine(to: CGPoint(x: 42, y: 108))
        glute.addCurve(to: CGPoint(x: 37, y: 137), control1: CGPoint(x: 37, y: 116), control2: CGPoint(x: 35, y: 128))
        glute.addQuadCurve(to: CGPoint(x: 59.3, y: 134), control: CGPoint(x: 48, y: 144))
        glute.closeSubpath()
        drawMuscle(&context, path: scaled(glute, in: size), group: .glutes)
        drawMuscle(&context, path: scaled(mirrored(glute), in: size), group: .glutes)

        // Hamstrings
        var ham = Path()
        ham.move(to: CGPoint(x: 37, y: 138))
        ham.addQuadCurve(to: CGPoint(x: 58.5, y: 135), control: CGPoint(x: 48, y: 145))
        ham.addCurve(to: CGPoint(x: 54, y: 186), control1: CGPoint(x: 60, y: 155), control2: CGPoint(x: 57, y: 173))
        ham.addLine(to: CGPoint(x: 42.5, y: 186))
        ham.addCurve(to: CGPoint(x: 37, y: 138), control1: CGPoint(x: 36, y: 168), control2: CGPoint(x: 34, y: 151))
        ham.closeSubpath()
        drawMuscle(&context, path: scaled(ham, in: size), group: .hamstrings)
        drawMuscle(&context, path: scaled(mirrored(ham), in: size), group: .hamstrings)

        // Hamstring vertical division line
        var hLine = Path()
        hLine.move(to: CGPoint(x: 47, y: 144))
        hLine.addLine(to: CGPoint(x: 48, y: 181))
        drawDetail(&context, path: scaled(hLine, in: size))
        drawDetail(&context, path: scaled(mirrored(hLine), in: size))

        // Calves (sculpted diamond gastrocnemius)
        var calf = Path()
        calf.move(to: CGPoint(x: 42.5, y: 188))
        calf.addLine(to: CGPoint(x: 54, y: 188))
        calf.addCurve(to: CGPoint(x: 50, y: 256), control1: CGPoint(x: 59, y: 208), control2: CGPoint(x: 53, y: 235))
        calf.addLine(to: CGPoint(x: 44.5, y: 256))
        calf.addCurve(to: CGPoint(x: 42.5, y: 188), control1: CGPoint(x: 39, y: 232), control2: CGPoint(x: 38, y: 208))
        calf.closeSubpath()
        drawMuscle(&context, path: scaled(calf, in: size), group: .calves)
        drawMuscle(&context, path: scaled(mirrored(calf), in: size), group: .calves)

        // Calf split line
        var cLine = Path()
        cLine.move(to: CGPoint(x: 48, y: 194))
        cLine.addQuadCurve(to: CGPoint(x: 47.5, y: 228), control: CGPoint(x: 48.5, y: 211))
        drawDetail(&context, path: scaled(cLine, in: size))
        drawDetail(&context, path: scaled(mirrored(cLine), in: size))

        // Feet
        var foot = Path()
        foot.move(to: CGPoint(x: 44.5, y: 257))
        foot.addLine(to: CGPoint(x: 50, y: 257))
        foot.addQuadCurve(to: CGPoint(x: 51, y: 274), control: CGPoint(x: 52, y: 266))
        foot.addQuadCurve(to: CGPoint(x: 37, y: 274), control: CGPoint(x: 44, y: 276))
        foot.addQuadCurve(to: CGPoint(x: 44.5, y: 257), control: CGPoint(x: 40, y: 266))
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
