import SwiftUI
import Combine

struct WorkoutView: View {
    @EnvironmentObject private var workoutStore: WorkoutStore
    @EnvironmentObject private var exerciseStore: ExerciseStore

    @State private var selectedMuscleIndex = 0
    @State private var activeWorkout: Workout?
    @State private var showCalendar = false

    private var statuses: [MuscleRecoveryStatus] {
        workoutStore.recoveryStatuses(using: exerciseStore)
    }

    private var currentAmbientColor: Color {
        guard !statuses.isEmpty else { return GymmiTheme.recoveryAmbientColor(1.0) }
        return GymmiTheme.recoveryAmbientColor(statuses[min(selectedMuscleIndex, statuses.count - 1)].recoveryFraction)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [currentAmbientColor, GymmiTheme.background, GymmiTheme.background],
                    startPoint: .top,
                    endPoint: .center
                )
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.35), value: selectedMuscleIndex)

                GymmiDuoSplit(spacing: 16) {
                    ScrollView {
                        VStack(spacing: 20) {
                            muscleCarouselSection
                            actionButtonsRow
                        }
                        .padding(.horizontal)
                        .padding(.top, 8)
                        .padding(.bottom, 16)
                    }
                } secondary: {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 22) {
                            myWeekTeaserCard
                            templatesSection
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle(workoutStore.preferHebrew ? "אימון" : "Workout")
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    Button { showCalendar = true } label: {
                        Image(systemName: "calendar")
                    }
                    Button {
                        activeWorkout = workoutStore.startWorkout(title: workoutStore.preferHebrew ? "אימון כוח" : "Strength Workout")
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .navigationDestination(isPresented: $showCalendar) {
                WorkoutCalendarView()
            }
            .sheet(item: $activeWorkout) { workout in
                NavigationStack {
                    WorkoutDetailView(workout: workout)
                }
            }
        }
    }

    private var muscleCarouselSection: some View {
        VStack(spacing: 10) {
            TabView(selection: $selectedMuscleIndex) {
                ForEach(Array(statuses.enumerated()), id: \.element.id) { index, status in
                    MuscleRecoveryGauge(status: status, preferHebrew: workoutStore.preferHebrew)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 290)

            HStack(spacing: 8) {
                ForEach(0..<statuses.count, id: \.self) { index in
                    Circle()
                        .fill(index == selectedMuscleIndex ? Color.white : Color.white.opacity(0.25))
                        .frame(width: index == selectedMuscleIndex ? 7 : 5, height: index == selectedMuscleIndex ? 7 : 5)
                }
            }
        }
    }

    private var actionButtonsRow: some View {
        HStack(spacing: 12) {
            Button {
                activeWorkout = workoutStore.startWorkout(title: workoutStore.preferHebrew ? "אימון כוח" : "Strength Workout")
            } label: {
                Text(workoutStore.preferHebrew ? "אימון ריק" : "Empty Workout")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.white)
                    .foregroundStyle(Color.black)
                    .clipShape(Capsule())
            }

            Button {
                let ready = statuses.filter { $0.recoveryFraction >= 0.8 }.prefix(2).map(\.muscle)
                let title = ready.isEmpty
                    ? (workoutStore.preferHebrew ? "אימון מותאם" : "Generated Workout")
                    : ready.map { workoutStore.preferHebrew ? $0.hebrewName : $0.displayName }.joined(separator: " + ")
                activeWorkout = workoutStore.startWorkout(title: title)
            } label: {
                Label(workoutStore.preferHebrew ? "צור אימון" : "Generate", systemImage: "sparkles")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(GymmiTheme.generatePurple)
                    .foregroundStyle(Color.white)
                    .clipShape(Capsule())
            }
        }
    }

    private var myWeekTeaserCard: some View {
        let dayLabels = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
        let weekDays = workoutStore.currentWeekDays
        let cal = Calendar.current

        return Button { showCalendar = true } label: {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text(workoutStore.preferHebrew ? "השבוע שלי" : "My Week")
                        .font(.headline).foregroundStyle(GymmiTheme.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.right").font(.subheadline.bold()).foregroundStyle(GymmiTheme.textSecondary)
                }
                HStack(spacing: 6) {
                    ForEach(Array(weekDays.enumerated()), id: \.offset) { idx, date in
                        let dayNum = cal.component(.day, from: date)
                        let dayWorkouts = workoutStore.workouts(on: date)
                        let isToday = cal.isDateInToday(date)
                        VStack(spacing: 6) {
                            CalendarDayBadge(dayNumber: dayNum, workouts: dayWorkouts, isToday: isToday, size: 38)
                            Text(dayLabels[idx]).font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(isToday ? Color.white : GymmiTheme.textSecondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                HStack(spacing: 20) {
                    HStack(spacing: 10) {
                        Image(systemName: "bolt.fill").font(.title3).foregroundStyle(GymmiTheme.bronze)
                        VStack(alignment: .leading, spacing: 1) {
                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                Text("\(workoutStore.currentWeekStreak)").font(.title2.monospacedDigit().bold()).foregroundStyle(GymmiTheme.textPrimary)
                                Text(workoutStore.preferHebrew ? "שבועות" : "Weeks").font(.subheadline).foregroundStyle(GymmiTheme.textSecondary)
                            }
                            Text(workoutStore.preferHebrew ? "רצף נוכחי" : "current streak").font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                        }
                    }
                    HStack(spacing: 10) {
                        ZStack {
                            Circle().stroke(GymmiTheme.bronze, lineWidth: 5).frame(width: 36, height: 36)
                            Image(systemName: "bolt.fill").font(.caption.bold()).foregroundStyle(GymmiTheme.bronze)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            HStack(alignment: .firstTextBaseline, spacing: 3) {
                                Text("\(workoutStore.weeklyActiveMinutes)").font(.title2.monospacedDigit().bold()).foregroundStyle(GymmiTheme.textPrimary)
                                Text("/ \(workoutStore.weeklyMinutesGoal)").font(.subheadline.monospacedDigit()).foregroundStyle(GymmiTheme.textSecondary)
                            }
                            Text(workoutStore.preferHebrew ? "דקות" : "minutes").font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                        }
                    }
                    Spacer()
                }
            }
            .gymmiCard()
        }
        .buttonStyle(.plain)
    }

    private var templatesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(workoutStore.preferHebrew ? "התבניות שלי" : "My Templates").font(.title3.bold())
                Spacer()
                NavigationLink(workoutStore.preferHebrew ? "הכל" : "View All") {
                    TemplatesListView()
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(GymmiTheme.textSecondary)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(workoutStore.templates) { template in
                        Button {
                            activeWorkout = workoutStore.startWorkout(from: template)
                        } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(LinearGradient(colors: [Color.white.opacity(0.92), Color.white.opacity(0.75)], startPoint: .top, endPoint: .bottom))
                                        .frame(width: 210, height: 220)
                                    Image(systemName: "figure.strengthtraining.traditional")
                                        .font(.system(size: 72, weight: .semibold))
                                        .foregroundStyle(Color.black.opacity(0.85))
                                }
                                Text(template.name).font(.headline).foregroundStyle(GymmiTheme.textPrimary).lineLimit(1)
                                Text(template.subtitle).font(.caption).foregroundStyle(GymmiTheme.textSecondary).lineLimit(1)
                                Text(GymmiTheme.formatCompactDuration(TimeInterval(template.estimatedMinutes * 60)))
                                    .font(.caption.monospacedDigit().bold())
                                    .foregroundStyle(GymmiTheme.bronze)
                                    .padding(.horizontal, 12).padding(.vertical, 5)
                                    .background(GymmiTheme.bronze.opacity(0.18))
                                    .clipShape(Capsule())
                            }
                            .frame(width: 210, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

struct WorkoutDetailView: View {
    @EnvironmentObject private var workoutStore: WorkoutStore
    @EnvironmentObject private var exerciseStore: ExerciseStore

    @State var workout: Workout
    @State private var showingPicker = false
    @State private var showCaptionSheet = false
    @State private var captionDraft = ""
    @State private var restRemaining = 0
    @State private var restTotal = 90
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var primaryMuscles: [GymmiMuscleGroup] { workout.primaryMuscles(using: exerciseStore) }

    /// Real HR samples downsampled to at most 40 bucket averages.
    /// Empty when the workout has no recorded samples — no fake curve.
    private var hrBars: [Double] {
        let samples = workout.heartRateSamples.sorted { $0.timestamp < $1.timestamp }
        guard !samples.isEmpty else { return [] }
        let buckets = min(40, samples.count)
        return (0..<buckets).map { b in
            let lo = b * samples.count / buckets
            let hi = max(lo + 1, (b + 1) * samples.count / buckets)
            let slice = samples[lo..<hi]
            return slice.reduce(0) { $0 + $1.bpm } / Double(slice.count)
        }
    }

    var body: some View {
        ScrollView {
            GymmiDuoSplit(spacing: 18) {
                VStack(alignment: .leading, spacing: 20) {
                    headerSection
                    summaryMetricsRow
                    if restRemaining > 0 { restTimerBanner }
                    workoutLogSection
                }
            } secondary: {
                VStack(alignment: .leading, spacing: 16) {
                    Text(workoutStore.preferHebrew ? "פרטים ונתונים" : "Details").font(.title3.bold())
                    MuscleSilhouetteCard(trainedMuscles: primaryMuscles, preferHebrew: workoutStore.preferHebrew)
                    heartRateCard
                    heartRateZonesCard
                    if let sourceName = workout.sourceTemplateName { sourceTemplateCard(name: sourceName) }
                    volumeProgressionCard
                }
            }
            .padding()
        }
        .background(GymmiTheme.background)
        .navigationTitle(workoutStore.preferHebrew ? "אימון" : "Workout")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingPicker) {
            ExerciseListView { exercise in
                workout.entries.append(WorkoutEntry(exerciseSlug: exercise.slug, exerciseName: exercise.name))
                persist()
                showingPicker = false
            }
        }
        .sheet(isPresented: $showCaptionSheet) {
            NavigationStack {
                Form {
                    TextField(workoutStore.preferHebrew ? "הוסף הערה..." : "Add a caption...", text: $captionDraft, axis: .vertical)
                        .lineLimit(3...6)
                }
                .navigationTitle(workoutStore.preferHebrew ? "הערה" : "Caption")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(workoutStore.preferHebrew ? "ביטול" : "Cancel") { showCaptionSheet = false } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(workoutStore.preferHebrew ? "שמור" : "Save") {
                            workout.notes = captionDraft
                            persist()
                            showCaptionSheet = false
                        }
                    }
                }
            }
            .presentationDetents([.medium])
        }
        .onChange(of: workoutStore.workouts) { _, newWorkouts in
            if let updated = newWorkouts.first(where: { $0.id == workout.id }), updated != workout {
                workout = updated
            }
        }
        .onReceive(ticker) { _ in
            if restRemaining > 0 {
                restRemaining -= 1
                RestCuePlayer.shared.handleRestTick(remaining: restRemaining, preferHebrew: workoutStore.preferHebrew)
            }
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(workout.date.formatted(date: .abbreviated, time: .shortened))
                .font(.caption).foregroundStyle(GymmiTheme.textSecondary)
            Text(workout.title).font(.title.bold())
            if !workout.notes.isEmpty {
                Text(workout.notes).font(.subheadline).foregroundStyle(GymmiTheme.textSecondary)
            }
            HStack(spacing: 10) {
                Button {
                    captionDraft = workout.notes
                    showCaptionSheet = true
                } label: {
                    Label(workoutStore.preferHebrew ? "הוסף הערה" : "Add Caption", systemImage: "text.alignleft")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(GymmiTheme.surface).clipShape(Capsule())
                }
                Button { showingPicker = true } label: {
                    Label(workoutStore.preferHebrew ? "הוסף תרגיל" : "Add Exercise", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(GymmiTheme.surface).foregroundStyle(GymmiTheme.accent).clipShape(Capsule())
                }
            }
        }
    }

    private var summaryMetricsRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(workoutStore.preferHebrew ? "זמן כולל" : "Total Time").font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                Text(GymmiTheme.formatCompactDuration(workout.duration)).font(.headline.monospacedDigit())
            }
            Spacer()
            VStack(alignment: .leading, spacing: 4) {
                Text(workoutStore.preferHebrew ? "נפח" : "Volume").font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                Text(workoutStore.weightUnit.format(workout.totalVolumeKg)).font(.headline.monospacedDigit())
            }
            Spacer()
            VStack(alignment: .leading, spacing: 4) {
                Text(workoutStore.preferHebrew ? "קלוריות" : "Calories").font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                Text(workout.activeCalories.map { "\(Int($0)) kcal" } ?? "—").font(.headline.monospacedDigit())
            }
        }
    }

    private var restTimerBanner: some View {
        HStack(spacing: 14) {
            RestTimerRing(remaining: restRemaining, total: restTotal, lineWidth: 6).frame(width: 64, height: 64)
            VStack(alignment: .leading, spacing: 2) {
                Text(workoutStore.preferHebrew ? "זמן מנוחה" : "Rest Timer").font(.headline)
                Text(workoutStore.preferHebrew ? "התאושש לפני הסט הבא" : "Recover before your next set").font(.caption).foregroundStyle(GymmiTheme.textSecondary)
            }
            Spacer()
            Button(workoutStore.preferHebrew ? "דלג" : "Skip") { restRemaining = 0 }
                .font(.caption.bold()).padding(.horizontal, 12).padding(.vertical, 7)
                .background(GymmiTheme.surfaceElevated).clipShape(Capsule())
        }
        .gymmiCard(elevated: true)
    }

    private var workoutLogSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(workoutStore.preferHebrew ? "פירוט אימון" : "Workout Log").font(.title3.bold())
            ForEach($workout.entries) { $entry in
                VStack(alignment: .leading, spacing: 10) {
                    Text(entry.exerciseName).font(.headline).foregroundStyle(GymmiTheme.accent)
                    ForEach($entry.sets) { $set in
                        HStack(spacing: 8) {
                            Button {
                                set.completed.toggle()
                                if set.completed {
                                    restTotal = workoutStore.defaultRestSeconds
                                    restRemaining = workoutStore.defaultRestSeconds
                                }
                                persist()
                            } label: {
                                Image(systemName: set.completed ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(set.completed ? GymmiTheme.accent : GymmiTheme.textSecondary)
                            }
                            Stepper(value: $set.weightKg, in: 0...500, step: 2.5) {
                                Text("\(set.weightKg, specifier: "%.1f") kg").font(.caption.monospacedDigit())
                            }
                            .onChange(of: set.weightKg) { _, _ in persist() }
                            Stepper(value: $set.reps, in: 0...100) {
                                Text("\(set.reps)").font(.caption.monospacedDigit())
                            }
                            .onChange(of: set.reps) { _, _ in persist() }
                        }
                    }
                    Button(workoutStore.preferHebrew ? "+ הוסף סט" : "+ Add Set") {
                        let last = entry.sets.last
                        entry.sets.append(WorkoutSet(weightKg: last?.weightKg ?? 0, reps: last?.reps ?? 10))
                        persist()
                    }
                    .font(.caption.bold()).foregroundStyle(GymmiTheme.accentBlue)
                }
                .gymmiCard()
            }

            if workout.finishedAt == nil {
                Button {
                    workout.finishedAt = Date()
                    persist()
                    Task {
                        _ = await HealthKitManager.shared.saveStrengthWorkout(start: workout.date, end: workout.finishedAt ?? Date())
                    }
                } label: {
                    Text(workoutStore.preferHebrew ? "סיים אימון" : "Finish Workout")
                        .font(.headline)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(GymmiTheme.accent).foregroundStyle(.black).clipShape(Capsule())
                }
            }
        }
    }

    private var heartRateCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(workoutStore.preferHebrew ? "דופק ממוצע" : "Average Heart Rate")
                .font(.caption).foregroundStyle(GymmiTheme.textSecondary)
            if let avg = workout.realAverageHeartRate {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(Int(avg.rounded()))").font(.title2.monospacedDigit().bold())
                    Text("BPM").font(.subheadline.bold()).foregroundStyle(GymmiTheme.bronze)
                    if let maxHR = workout.realMaxHeartRate {
                        Text(workoutStore.preferHebrew ? "· מקס׳ \(Int(maxHR.rounded()))" : "· max \(Int(maxHR.rounded()))")
                            .font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                    }
                }
                if !hrBars.isEmpty {
                    let lo = min(60, hrBars.min() ?? 60)
                    let hi = max(lo + 10, hrBars.max() ?? lo + 10)
                    HStack(alignment: .bottom, spacing: 4) {
                        ForEach(Array(hrBars.enumerated()), id: \.offset) { _, bpm in
                            Capsule().fill(GymmiTheme.heartRed)
                                .frame(maxWidth: .infinity)
                                .frame(height: 110 * max(0.08, min(1.0, (bpm - lo) / (hi - lo))))
                        }
                    }
                    .frame(height: 115, alignment: .bottom)
                } else {
                    Text(workoutStore.preferHebrew
                         ? "אין דגימות דופק לאימון הזה, לכן אין גרף."
                         : "No heart-rate samples for this workout, so no graph.")
                        .font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                }
            } else {
                Label(workoutStore.preferHebrew ? "אין נתוני דופק לאימון הזה" : "No heart-rate data for this workout",
                      systemImage: "heart.slash")
                    .font(.subheadline).foregroundStyle(GymmiTheme.textSecondary)
                Text(workoutStore.preferHebrew
                     ? "דופק יופיע כאן כשאימון יוקלט עם Apple Watch או ייובא עם אזורי דופק."
                     : "Heart rate appears here when a workout is recorded with Apple Watch or imported with zones.")
                    .font(.caption).foregroundStyle(GymmiTheme.textSecondary)
            }
        }
        .gymmiCard()
    }

    private var heartRateZonesCard: some View {
        let zoneColors: [Color] = [.blue, .mint, GymmiTheme.accent, .orange, GymmiTheme.heartRed]
        let zoneRanges = ["<105 bpm", "105-123 bpm", "124-141 bpm", "142-158 bpm", "159+ bpm"]
        return VStack(alignment: .leading, spacing: 10) {
            Text(workoutStore.preferHebrew ? "אזורי דופק" : "Heart Rate Training Zones").font(.headline)
            if let zones = workout.realHeartRateZoneSeconds {
                let maxZone = max(1, zones.max() ?? 1)
                ForEach(Array(zones.enumerated()), id: \.offset) { idx, seconds in
                    HStack(spacing: 8) {
                        Text("\(idx + 1)").font(.caption.bold()).frame(width: 14)
                        GeometryReader { geo in
                            HStack(spacing: 6) {
                                RoundedRectangle(cornerRadius: 6).fill(zoneColors[idx])
                                    .frame(width: max(seconds > 0 ? 8 : 0, (geo.size.width - 55) * (seconds / maxZone)), height: 20)
                                Text(Self.zoneDuration(seconds)).font(.caption.monospacedDigit().weight(.semibold))
                            }
                        }
                        .frame(height: 20)
                        Text(zoneRanges[idx]).font(.caption2.monospacedDigit()).foregroundStyle(GymmiTheme.textSecondary)
                    }
                }
            } else {
                Text(workoutStore.preferHebrew
                     ? "אין נתוני אזורי דופק לאימון הזה."
                     : "No heart-rate zone data for this workout.")
                    .font(.caption).foregroundStyle(GymmiTheme.textSecondary)
            }
        }
        .gymmiCard()
    }

    private static func zoneDuration(_ seconds: Double) -> String {
        let total = Int(seconds.rounded())
        if total >= 3600 { return String(format: "%d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60) }
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    private func sourceTemplateCard(name: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(workoutStore.preferHebrew ? "תבנית מקור" : "Source Template").font(.headline)
            HStack {
                Image(systemName: "list.bullet.rectangle.portrait.fill").foregroundStyle(GymmiTheme.accent)
                Text(name).font(.subheadline.bold())
                Spacer()
                Text("\(workout.entries.count) • \(workout.completedSets) sets").font(.caption).foregroundStyle(GymmiTheme.textSecondary)
            }
        }
        .gymmiCard()
    }

    private var volumeProgressionCard: some View {
        let hist = workoutStore.volumeHistory(for: workout.title)
        let values = hist.isEmpty ? [workout.totalVolumeKg] : hist
        let maxVal = max(1, values.max() ?? 1)
        return VStack(alignment: .leading, spacing: 10) {
            Text(workoutStore.preferHebrew ? "התקדמות נפח" : "Volume Progression").font(.headline)
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(workoutStore.preferHebrew ? "שיא נפח" : "Max Volume").font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                    Text(workoutStore.weightUnit.format(maxVal)).font(.title3.monospacedDigit().bold())
                }
                Spacer()
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(Array(values.enumerated()), id: \.offset) { idx, val in
                        RoundedRectangle(cornerRadius: 4)
                            .fill(idx == values.count - 1 ? GymmiTheme.volumePurple : Color.white.opacity(0.14))
                            .frame(width: 14, height: max(8, 52 * (val / maxVal)))
                    }
                }
            }
        }
        .gymmiCard()
    }

    private func persist() { workoutStore.update(workout) }
}
