import SwiftUI
import Combine
import UniformTypeIdentifiers

struct WorkoutView: View {
    @EnvironmentObject private var workoutStore: WorkoutStore
    @EnvironmentObject private var exerciseStore: ExerciseStore
    @EnvironmentObject private var phoneConnectivity: PhoneConnectivityManager
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var selectedMuscleIndex = 0
    @State private var activeWorkout: Workout?
    @State private var showCalendar = false
    @State private var showGenerator = false
    @State private var showMuscleRecovery = false

    private var hebrew: Bool { workoutStore.preferHebrew }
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

                if horizontalSizeClass == .regular {
                    HStack(alignment: .top, spacing: 16) {
                        ScrollView {
                            primaryContent
                                .padding(.horizontal)
                                .padding(.top, 8)
                                .padding(.bottom, 16)
                        }
                        .frame(maxWidth: .infinity)

                        ScrollView {
                            secondaryContent
                                .padding()
                        }
                        .frame(maxWidth: .infinity)
                    }
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 22) {
                            primaryContent
                            secondaryContent
                        }
                        .padding(.horizontal)
                        .padding(.top, 8)
                        .padding(.bottom, 24)
                    }
                }
            }
            .navigationTitle(hebrew ? "אימון" : "Workout")
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    Button { showCalendar = true } label: {
                        Image(systemName: "calendar")
                    }
                    Button {
                        startAndOpen(workoutStore.startWorkout(
                            title: hebrew ? "אימון כוח" : "Strength Workout"))
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .navigationDestination(isPresented: $showCalendar) {
                WorkoutCalendarView()
            }
            .navigationDestination(isPresented: $showMuscleRecovery) {
                MuscleRecoveryView()
            }
            .sheet(item: $activeWorkout) { workout in
                NavigationStack {
                    WorkoutDetailView(workout: workout)
                }
            }
            .sheet(isPresented: $showGenerator) {
                GenerateWorkoutSheet { options in
                    let workout = workoutStore.generateWorkout(
                        options: options, exerciseStore: exerciseStore)
                    showGenerator = false
                    startAndOpen(workout)
                }
            }
        }
    }

    private var primaryContent: some View {
        VStack(spacing: 20) {
            muscleCarouselSection
            actionButtonsRow
            if let active = workoutStore.activeWorkout {
                continueWorkoutCard(active)
            }
        }
    }

    private var secondaryContent: some View {
        VStack(alignment: .leading, spacing: 22) {
            myWeekTeaserCard
            templatesSection
        }
    }

    /// Open a workout and send its plan to the watch.
    private func startAndOpen(_ workout: Workout) {
        sendPlanToWatch(workout)
        activeWorkout = workout
    }

    private func sendPlanToWatch(_ workout: Workout) {
        let plan = workout.entries.map { entry in
            WatchExercise(
                slug: entry.exerciseSlug,
                name: entry.exerciseName,
                primaryMuscle: exerciseStore.exercise(slug: entry.exerciseSlug)?.primaryMuscles.first,
                targetReps: entry.sets.first?.reps,
                targetSets: entry.sets.count)
        }
        if !plan.isEmpty {
            phoneConnectivity.sendPlan(plan)
            if let first = plan.first {
                phoneConnectivity.sendSelectedExercise(first)
            }
        }
    }

    private func continueWorkoutCard(_ workout: Workout) -> some View {
        Button { startAndOpen(workout) } label: {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(hebrew ? "המשך אימון" : "Continue Workout")
                        .font(.headline).foregroundStyle(GymmiTheme.textPrimary)
                    Text("\(workout.title) · \(workout.completedSets)/\(workout.totalSets) "
                         + (hebrew ? "סטים" : "sets"))
                        .font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                }
                Spacer()
                Image(systemName: "play.circle.fill")
                    .font(.title).foregroundStyle(GymmiTheme.brandBlue)
            }
            .gymmiCard(elevated: true)
        }
        .buttonStyle(.plain)
    }

    private var muscleCarouselSection: some View {
        VStack(spacing: 10) {
            TabView(selection: $selectedMuscleIndex) {
                ForEach(Array(statuses.enumerated()), id: \.element.id) { index, status in
                    Button {
                        showMuscleRecovery = true
                    } label: {
                        MuscleRecoveryGauge(status: status, preferHebrew: false)
                    }
                    .buttonStyle(.plain)
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 290)

            HStack(spacing: 8) {
                ForEach(0..<statuses.count, id: \.self) { index in
                    Circle()
                        .fill(index == selectedMuscleIndex
                              ? GymmiTheme.textPrimary
                              : GymmiTheme.textPrimary.opacity(0.25))
                        .frame(width: index == selectedMuscleIndex ? 7 : 5,
                               height: index == selectedMuscleIndex ? 7 : 5)
                }
            }
        }
    }

    private var actionButtonsRow: some View {
        HStack(spacing: 12) {
            Button {
                startAndOpen(workoutStore.startWorkout(title: "Strength Workout"))
            } label: {
                Label("Start Workout", systemImage: "play.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(GymmiTheme.textPrimary)
                    .foregroundStyle(GymmiTheme.background)
                    .clipShape(Capsule())
            }

            Button {
                showGenerator = true
            } label: {
                Label(hebrew ? "צור אימון" : "Generate", systemImage: "sparkles")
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
        let sundayFirst = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
        let dayLabels = workoutStore.startWeekOnSunday
            ? sundayFirst
            : Array(sundayFirst.dropFirst()) + [sundayFirst[0]]
        let weekDays = workoutStore.currentWeekDays
        let cal = Calendar.current

        return Button { showCalendar = true } label: {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text(hebrew ? "השבוע שלי" : "My Week")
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
                                .foregroundStyle(isToday ? GymmiTheme.textPrimary : GymmiTheme.textSecondary)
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
                                Text(hebrew ? "שבועות" : "Weeks").font(.subheadline).foregroundStyle(GymmiTheme.textSecondary)
                            }
                            Text(hebrew ? "רצף נוכחי" : "current streak").font(.caption).foregroundStyle(GymmiTheme.textSecondary)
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
                            Text(hebrew ? "דקות" : "minutes").font(.caption).foregroundStyle(GymmiTheme.textSecondary)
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
                Text(hebrew ? "התבניות שלי" : "My Templates").font(.title3.bold())
                Spacer()
                NavigationLink(hebrew ? "הכל" : "View All") {
                    TemplatesListView()
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(GymmiTheme.textSecondary)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(workoutStore.templates) { template in
                        Button {
                            startAndOpen(workoutStore.startWorkout(
                                from: template, exerciseStore: exerciseStore))
                        } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                ZStack {
                                    if let firstSlug = template.items.first?.exerciseSlug {
                                        ExerciseThumbnailView(slug: firstSlug, fillContainer: true, cornerRadius: 18)
                                        LinearGradient(
                                            colors: [.clear, .black.opacity(0.28)],
                                            startPoint: .center,
                                            endPoint: .bottom
                                        )
                                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                    } else {
                                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            .fill(LinearGradient(
                                                colors: [GymmiTheme.brandBlue.opacity(0.85),
                                                         GymmiTheme.berry.opacity(0.85)],
                                                startPoint: .top, endPoint: .bottom))
                                        Image(systemName: "figure.strengthtraining.traditional")
                                            .font(.system(size: 72, weight: .semibold))
                                            .foregroundStyle(Color.white.opacity(0.9))
                                    }
                                }
                                .frame(width: 210, height: 220)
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

/// Generate-workout options (local rule-based generator with
/// the same inputs as a server/AI-driven generator).
struct GenerateWorkoutSheet: View {
    @EnvironmentObject private var workoutStore: WorkoutStore
    @Environment(\.dismiss) private var dismiss
    var onGenerate: (WorkoutGeneratorOptions) -> Void

    @State private var minutes = 45
    @State private var intensity: WorkoutGeneratorOptions.Intensity = .medium
    @State private var selectedMuscles: Set<GymmiMuscleGroup> = []
    @State private var equipment: String? = nil
    @State private var supersets = false
    @State private var warmupSet = true

    private var hebrew: Bool { workoutStore.preferHebrew }
    private let equipmentChoices: [(String?, String, String)] = [
        (nil, "כל הציוד", "All equipment"),
        ("bodyweight", "משקל גוף", "Bodyweight"),
        ("dumbbells", "משקולות יד", "Dumbbells"),
        ("barbell", "מוט", "Barbell"),
        ("cables", "כבלים", "Cables"),
        ("machine", "מכונות", "Machines"),
        ("kettlebell", "קטלבל", "Kettlebell"),
        ("bands", "גומיות", "Bands")
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section(hebrew ? "משך" : "Duration") {
                    Picker(hebrew ? "דקות" : "Minutes", selection: $minutes) {
                        ForEach([30, 45, 60, 75, 90], id: \.self) { value in
                            Text("\(value)").tag(value)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                Section(hebrew ? "עצימות" : "Intensity") {
                    Picker(hebrew ? "עצימות" : "Intensity", selection: $intensity) {
                        ForEach(WorkoutGeneratorOptions.Intensity.allCases) { level in
                            Text(hebrew ? level.hebrewName : level.rawValue.capitalized).tag(level)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                Section(hebrew ? "קבוצות שרירים (ריק = לפי התאוששות)" : "Muscle groups (empty = by recovery)") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 8)], spacing: 8) {
                        ForEach(GymmiMuscleGroup.allCases) { muscle in
                            let selected = selectedMuscles.contains(muscle)
                            Button {
                                if selected { selectedMuscles.remove(muscle) }
                                else { selectedMuscles.insert(muscle) }
                            } label: {
                                Text(hebrew ? muscle.hebrewName : muscle.displayName)
                                    .font(.subheadline.weight(.medium))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(selected ? GymmiTheme.brandBlue : GymmiTheme.surfaceElevated)
                                    .foregroundStyle(selected ? Color.white : GymmiTheme.textPrimary)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Section(hebrew ? "ציוד זמין" : "Available equipment") {
                    Picker(hebrew ? "ציוד" : "Equipment", selection: $equipment) {
                        ForEach(Array(equipmentChoices.enumerated()), id: \.offset) { _, choice in
                            Text(hebrew ? choice.1 : choice.2).tag(choice.0)
                        }
                    }
                }
                Section {
                    Toggle(hebrew ? "סופרסטים" : "Supersets", isOn: $supersets)
                    Toggle(hebrew ? "סט חימום" : "Warm-up set", isOn: $warmupSet)
                }
                Section {
                    Button {
                        var options = WorkoutGeneratorOptions()
                        options.minutes = minutes
                        options.intensity = intensity
                        options.muscleGroups = GymmiMuscleGroup.allCases.filter {
                            selectedMuscles.contains($0)
                        }
                        options.equipment = equipment.map { [$0] } ?? []
                        options.includeSupersets = supersets
                        options.includeWarmupSet = warmupSet
                        onGenerate(options)
                    } label: {
                        Label(hebrew ? "צור אימון" : "Generate Workout", systemImage: "sparkles")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .navigationTitle(hebrew ? "צור אימון" : "Generate Workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(hebrew ? "ביטול" : "Cancel") { dismiss() }
                }
            }
        }
    }
}

struct WorkoutDetailView: View {
    @EnvironmentObject private var workoutStore: WorkoutStore
    @EnvironmentObject private var exerciseStore: ExerciseStore
    @EnvironmentObject private var phoneConnectivity: PhoneConnectivityManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    @State var workout: Workout
    @State private var showingPicker = false
    @State private var swapTarget: SwapTarget?
    @State private var showCaptionSheet = false
    @State private var captionDraft = ""
    @State private var restRemaining = 0
    @State private var restTotal = 90
    @State private var restEndsAt: Date?
    @State private var now = Date()
    @State private var showDiscardConfirm = false
    @State private var showFinishConfirm = false
    @State private var savedAsTemplate = false
    @State private var showSummarySheet = false
    @State private var collapsedEntryIds: Set<UUID> = []
    @State private var draggedEntryId: UUID?
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var hebrew: Bool { workoutStore.preferHebrew }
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
        let isActive = workout.finishedAt == nil
        return ZStack(alignment: .bottom) {
            ScrollView {
                if isActive {
                    activeWorkoutContent
                        .padding()
                        .padding(.bottom, restRemaining > 0 ? 150 : 96)
                } else {
                    GymmiDuoSplit(spacing: 18) {
                        VStack(alignment: .leading, spacing: 18) {
                            headerSection
                            summaryMetricsRow
                            workoutLogSection
                            finishSection
                        }
                    } secondary: {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Details").font(.title3.bold())
                            MuscleSilhouetteCard(trainedMuscles: primaryMuscles, preferHebrew: false)
                            heartRateCard
                            heartRateZonesCard
                            if let sourceName = workout.sourceTemplateName { sourceTemplateCard(name: sourceName) }
                            volumeProgressionCard
                        }
                    }
                    .padding()
                    .padding(.bottom, 32)
                }
            }

            VStack(spacing: 10) {
                if isActive {
                    HStack(spacing: 12) {
                        Button {
                            showingPicker = true
                        } label: {
                            Label("Add", systemImage: "sparkles")
                                .font(.subheadline.bold())
                                .padding(.horizontal, 20)
                                .padding(.vertical, 13)
                                .background(GymmiTheme.generatePurple)
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                                .shadow(color: .black.opacity(0.28), radius: 8, y: 4)
                        }
                        .buttonStyle(.plain)

                        Button {
                            showingPicker = true
                        } label: {
                            Image(systemName: "plus")
                                .font(.title3.weight(.bold))
                                .frame(width: 48, height: 48)
                                .background(Color.white)
                                .foregroundStyle(.black)
                                .clipShape(Circle())
                                .shadow(color: .black.opacity(0.28), radius: 8, y: 4)
                        }
                        .buttonStyle(.plain)
                    }
                }

                if restRemaining > 0 {
                    floatingRestBar
                }
            }
            .padding(.bottom, 12)
            .padding(.horizontal, 16)
        }
        .background(GymmiTheme.background)
        .navigationTitle(isActive ? GymmiTheme.formatDuration(liveDuration) : "Workout")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isActive {
                ToolbarItemGroup(placement: .primaryAction) {
                    Menu {
                        Button {
                            captionDraft = workout.notes
                            showCaptionSheet = true
                        } label: {
                            Label("Add Caption", systemImage: "text.alignleft")
                        }
                        Button {
                            _ = workoutStore.saveAsTemplate(workout)
                            savedAsTemplate = true
                            GymmiHaptics.success()
                        } label: {
                            Label(savedAsTemplate ? "Saved as Template" : "Save as Template",
                                  systemImage: savedAsTemplate ? "checkmark" : "square.and.arrow.down")
                        }
                        .disabled(savedAsTemplate)
                        Divider()
                        Button(role: .destructive) {
                            showDiscardConfirm = true
                        } label: {
                            Label("Discard Workout", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.subheadline.weight(.semibold))
                    }

                    Button {
                        finishWorkout()
                    } label: {
                        Image(systemName: "flag.checkered")
                            .font(.subheadline.weight(.semibold))
                    }
                }
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    UIApplication.shared.sendAction(
                        #selector(UIResponder.resignFirstResponder),
                        to: nil, from: nil, for: nil)
                }
                .font(.subheadline.bold())
            }
        }
        .sheet(isPresented: $showingPicker) {
            ExerciseListView(
                onSelectMultiple: { exercises in
                    for exercise in exercises {
                        addExercise(exercise)
                    }
                    showingPicker = false
                }
            )
        }
        .sheet(item: $swapTarget) { target in
            ExerciseListView(onSelect: { exercise in
                swapExercise(entryId: target.id, to: exercise)
                swapTarget = nil
            })
        }
        .sheet(isPresented: $showCaptionSheet) {
            NavigationStack {
                Form {
                    TextField(hebrew ? "הוסף הערה..." : "Add a caption...", text: $captionDraft, axis: .vertical)
                        .lineLimit(3...6)
                }
                .navigationTitle(hebrew ? "הערה" : "Caption")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(hebrew ? "ביטול" : "Cancel") { showCaptionSheet = false } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(hebrew ? "שמור" : "Save") {
                            workout.notes = captionDraft
                            persist()
                            showCaptionSheet = false
                        }
                    }
                }
            }
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showSummarySheet) {
            WorkoutSummarySheet(
                workout: workout,
                onDone: {
                    showSummarySheet = false
                    dismiss()
                },
                onKeepViewing: {
                    showSummarySheet = false
                }
            )
            .environmentObject(workoutStore)
            .environmentObject(exerciseStore)
        }
        .confirmationDialog(
            "\(workout.completedSets)/\(workout.totalSets) Sets Logged",
            isPresented: $showFinishConfirm,
            titleVisibility: .visible
        ) {
            Button("Log All Sets") {
                for eIdx in workout.entries.indices {
                    for sIdx in workout.entries[eIdx].sets.indices {
                        workout.entries[eIdx].sets[sIdx].completed = true
                    }
                }
                completeAndShowSummary()
            }
            let unlogged = max(0, workout.totalSets - workout.completedSets)
            Button("Discard \(unlogged) Unlogged \(unlogged == 1 ? "Set" : "Sets")", role: .destructive) {
                for eIdx in workout.entries.indices {
                    workout.entries[eIdx].sets.removeAll { !$0.completed }
                }
                workout.entries.removeAll { $0.sets.isEmpty }
                completeAndShowSummary()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Some sets are not checked off yet.")
        }
        .confirmationDialog(
            hebrew ? "למחוק את האימון?" : "Discard this workout?",
            isPresented: $showDiscardConfirm, titleVisibility: .visible
        ) {
            Button(hebrew ? "מחק אימון" : "Discard Workout", role: .destructive) {
                NotificationManager.shared.cancelRestEnd()
                workoutStore.delete(workout)
                dismiss()
            }
            Button(hebrew ? "ביטול" : "Cancel", role: .cancel) {}
        }
        .onChange(of: workoutStore.workouts) { _, newWorkouts in
            if let updated = newWorkouts.first(where: { $0.id == workout.id }), updated != workout {
                workout = updated
            }
        }
        .onReceive(ticker) { _ in
            guard workout.finishedAt == nil || restEndsAt != nil else { return }
            now = Date()
            updateRestCountdown()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                now = Date()
                updateRestCountdown()
            }
        }
    }

    // MARK: Header / summary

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
                    Label(hebrew ? "הוסף הערה" : "Add Caption", systemImage: "text.alignleft")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(GymmiTheme.surface).clipShape(Capsule())
                }
                Button { showingPicker = true } label: {
                    Label(hebrew ? "הוסף תרגיל" : "Add Exercise", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(GymmiTheme.surface).foregroundStyle(GymmiTheme.brandBlue).clipShape(Capsule())
                }
            }
        }
    }

    private var liveDuration: TimeInterval {
        max(0, (workout.finishedAt ?? now).timeIntervalSince(workout.date))
    }

    private var summaryMetricsRow: some View {
        let estimated = workoutStore.estimatedCalories(for: workout, exerciseStore: exerciseStore)
        return HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(hebrew ? "זמן כולל" : "Total Time").font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                Text(GymmiTheme.formatCompactDuration(liveDuration)).font(.headline.monospacedDigit())
            }
            Spacer()
            VStack(alignment: .leading, spacing: 4) {
                Text(hebrew ? "נפח" : "Volume").font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                Text(workoutStore.weightUnit.format(workout.totalVolumeKg)).font(.headline.monospacedDigit())
            }
            Spacer()
            VStack(alignment: .leading, spacing: 4) {
                Text(hebrew ? "קלוריות" : "Calories").font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                if let kcal = workout.activeCalories {
                    Text("\(Int(kcal)) kcal").font(.headline.monospacedDigit())
                } else if estimated > 0 {
                    Text("~\(Int(estimated.rounded())) kcal")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(GymmiTheme.textSecondary)
                } else {
                    Text("—").font(.headline.monospacedDigit())
                }
            }
        }
    }

    private var restTimerBanner: some View {
        HStack(spacing: 14) {
            RestTimerRing(remaining: restRemaining, total: restTotal, lineWidth: 6).frame(width: 64, height: 64)
            VStack(alignment: .leading, spacing: 2) {
                Text(hebrew ? "זמן מנוחה" : "Rest Timer").font(.headline)
                Text(hebrew ? "התאושש לפני הסט הבא" : "Recover before your next set").font(.caption).foregroundStyle(GymmiTheme.textSecondary)
            }
            Spacer()
            Button("-15") { adjustRest(by: -15) }
                .font(.caption.bold()).padding(.horizontal, 10).padding(.vertical, 7)
                .background(GymmiTheme.surfaceElevated).clipShape(Capsule())
            Button("+15") { adjustRest(by: 15) }
                .font(.caption.bold()).padding(.horizontal, 10).padding(.vertical, 7)
                .background(GymmiTheme.surfaceElevated).clipShape(Capsule())
            Button("Skip") {
                restEndsAt = nil
                restRemaining = 0
                NotificationManager.shared.cancelRestEnd()
            }
            .font(.caption.bold()).padding(.horizontal, 12).padding(.vertical, 7)
            .background(GymmiTheme.surfaceElevated).clipShape(Capsule())
        }
        .gymmiCard(elevated: true)
    }

    private func updateRestCountdown() {
        guard let end = restEndsAt else { return }
        let updated = max(0, Int(ceil(end.timeIntervalSinceNow)))
        if updated != restRemaining {
            restRemaining = updated
            if updated > 0 {
                RestCuePlayer.shared.handleRestTick(remaining: updated, preferHebrew: false)
            } else {
                restEndsAt = nil
                GymmiHaptics.success()
            }
        }
    }

    private func adjustRest(by delta: Int) {
        let base = restEndsAt ?? Date()
        let nextRemaining = max(0, Int(ceil(base.timeIntervalSinceNow)) + delta)
        restRemaining = nextRemaining
        if nextRemaining > 0 {
            restEndsAt = Date().addingTimeInterval(TimeInterval(nextRemaining))
            restTotal = max(restTotal, nextRemaining)
            if workoutStore.restAlarmEnabled {
                NotificationManager.shared.scheduleRestEnd(after: nextRemaining, hebrew: false)
            }
        } else {
            restEndsAt = nil
            NotificationManager.shared.cancelRestEnd()
        }
    }

    private func startRest(seconds: Int) {
        guard seconds > 0 else { return }
        restTotal = seconds
        restRemaining = seconds
        restEndsAt = Date().addingTimeInterval(TimeInterval(seconds))
        if workoutStore.restAlarmEnabled {
            NotificationManager.shared.requestAuthorization()
            NotificationManager.shared.scheduleRestEnd(after: seconds, hebrew: false)
        }
    }

    // MARK: Workout log

    private var activeWorkoutContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            if workout.entries.isEmpty {
                VStack(spacing: 12) {
                    Spacer(minLength: 90)
                    Text("Tap + to add exercises and start logging your workout.")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(GymmiTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                    Spacer(minLength: 90)
                }
                .frame(maxWidth: .infinity)
            } else {
                ForEach($workout.entries) { $entry in
                    let currentId = entry.id
                    entryCard(entry: $entry)
                        .opacity(draggedEntryId == currentId ? 0.45 : 1.0)
                        .onDrag {
                            draggedEntryId = currentId
                            return NSItemProvider(object: currentId.uuidString as NSString)
                        }
                        .onDrop(
                            of: [.text],
                            delegate: ExerciseDropDelegate(
                                targetId: currentId,
                                entries: $workout.entries,
                                draggedId: $draggedEntryId,
                                onMoved: { persistAndSendPlan() }
                            )
                        )
                }
            }
        }
    }

    private var floatingRestBar: some View {
        let elapsed = max(0, restTotal - restRemaining)
        let progress = max(0, min(1, Double(elapsed) / Double(max(1, restTotal))))
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(GymmiTheme.formatDuration(TimeInterval(elapsed)))
                    .font(.subheadline.monospacedDigit().bold())
                    .foregroundStyle(GymmiTheme.recoveryOrange)
                Spacer()
                Text("/ \(GymmiTheme.formatDuration(TimeInterval(restTotal)))")
                    .font(.caption.monospacedDigit().weight(.semibold))
                    .foregroundStyle(GymmiTheme.textSecondary)
                Button("Skip") {
                    restEndsAt = nil
                    restRemaining = 0
                    NotificationManager.shared.cancelRestEnd()
                }
                .font(.caption.bold())
                .foregroundStyle(GymmiTheme.textPrimary)
                .padding(.leading, 8)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.14))
                    Capsule()
                        .fill(GymmiTheme.recoveryOrange)
                        .frame(width: max(6, geo.size.width * progress))
                        .animation(.linear(duration: 0.25), value: progress)
                }
            }
            .frame(height: 6)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(GymmiTheme.surfaceElevated.opacity(0.95))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(GymmiTheme.border, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
    }

    private func finishWorkout() {
        let unlogged = workout.totalSets - workout.completedSets
        if workout.totalSets > 0 && unlogged > 0 {
            showFinishConfirm = true
        } else {
            completeAndShowSummary()
        }
    }

    private func completeAndShowSummary() {
        workout.finishedAt = Date()
        persist()
        restEndsAt = nil
        restRemaining = 0
        NotificationManager.shared.cancelRestEnd()
        GymmiHaptics.success()
        let start = workout.date
        let end = workout.finishedAt ?? Date()
        let kind = workout.kind
        Task {
            _ = await HealthKitManager.shared.saveWorkout(kind: kind, start: start, end: end)
        }
        showSummarySheet = true
    }

    private var workoutLogSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Workout Log (\(workout.totalSets))")
                    .font(.title3.bold())
                Spacer()
                if workout.entries.count > 1 {
                    Label("Hold & drag to reorder", systemImage: "line.3.horizontal")
                        .font(.caption2)
                        .foregroundStyle(GymmiTheme.textTertiary)
                }
            }
            if workout.entries.isEmpty {
                Text("Add an exercise to get started.")
                    .font(.subheadline).foregroundStyle(GymmiTheme.textSecondary)
            }
            ForEach($workout.entries) { $entry in
                let currentId = entry.id
                entryCard(entry: $entry)
                    .opacity(draggedEntryId == currentId ? 0.45 : 1.0)
                    .onDrag {
                        draggedEntryId = currentId
                        return NSItemProvider(object: currentId.uuidString as NSString)
                    }
                    .onDrop(
                        of: [.text],
                        delegate: ExerciseDropDelegate(
                            targetId: currentId,
                            entries: $workout.entries,
                            draggedId: $draggedEntryId,
                            onMoved: { persistAndSendPlan() }
                        )
                    )
            }
        }
    }

    private func toggleCollapsed(_ entryId: UUID) {
        withAnimation(.easeInOut(duration: 0.22)) {
            if collapsedEntryIds.contains(entryId) {
                collapsedEntryIds.remove(entryId)
            } else {
                collapsedEntryIds.insert(entryId)
            }
        }
    }

    @ViewBuilder
    private func entryCard(entry: Binding<WorkoutEntry>) -> some View {
        let current = entry.wrappedValue
        let exercise = exerciseStore.exercise(slug: current.exerciseSlug)
        let isCollapsed = collapsedEntryIds.contains(current.id)
        let unit = current.effectiveWeightUnit(default: workoutStore.weightUnit)
        let activeSetId = current.sets.first(where: { !$0.completed })?.id

        VStack(alignment: .leading, spacing: 0) {
            entryHeader(entry: current, isCollapsed: isCollapsed)

            if !isCollapsed {
                tableHeaderRow(entryId: current.id, exercise: exercise, unit: unit)
                    .padding(.top, 14)
                    .padding(.bottom, 6)

                VStack(spacing: 6) {
                    ForEach(Array(current.sets.enumerated()), id: \.element.id) { index, set in
                        setTableRow(
                            entryId: current.id,
                            entryDefaultRest: current.restSeconds,
                            set: set,
                            displayNumber: workingSetNumber(in: current.sets, upTo: index),
                            isActive: set.id == activeSetId,
                            exercise: exercise,
                            unit: unit
                        )
                    }
                }

                Button {
                    addSet(to: current.id, exercise: exercise)
                } label: {
                    Label("Add Set", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(GymmiTheme.textPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(GymmiTheme.surfaceElevated)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 12)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(GymmiTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(current.supersetId != nil
                        ? GymmiTheme.berry.opacity(0.7)
                        : GymmiTheme.border,
                        lineWidth: current.supersetId != nil ? 2 : 1)
        )
    }

    private func entryHeader(entry: WorkoutEntry, isCollapsed: Bool) -> some View {
        HStack(spacing: 12) {
            ExerciseThumbnailView(slug: entry.exerciseSlug, size: 52, cornerRadius: 14)

            VStack(alignment: .leading, spacing: 6) {
                Text(entry.exerciseName)
                    .font(.headline.bold())
                    .foregroundStyle(GymmiTheme.textPrimary)
                    .lineLimit(2)

                HStack(spacing: 5) {
                    ForEach(entry.sets) { set in
                        Capsule()
                            .fill(set.completed ? GymmiTheme.bronze : GymmiTheme.textPrimary.opacity(0.16))
                            .frame(width: 18, height: 3.5)
                    }
                    if entry.supersetId != nil {
                        Text("Superset")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(GymmiTheme.berry)
                            .padding(.leading, 4)
                    }
                }
            }

            Spacer(minLength: 4)

            entryMenu(entry: entry)
        }
        .contentShape(Rectangle())
        .onTapGesture { toggleCollapsed(entry.id) }
    }

    private func tableHeaderRow(entryId: UUID, exercise: Exercise?, unit: WeightUnit) -> some View {
        let metric = exercise?.primaryMetricValue ?? "reps"
        let metricTitle = metric == "time" ? "Time" : (metric == "distance" ? "Dist" : "Reps")
        return HStack(spacing: 6) {
            Text("Set")
                .font(.caption.weight(.semibold))
                .foregroundStyle(GymmiTheme.textSecondary)
                .frame(width: 44, alignment: .center)

            Text("Rest")
                .font(.caption.weight(.semibold))
                .foregroundStyle(GymmiTheme.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(GymmiTheme.surfaceElevated)
                .clipShape(Capsule())
                .frame(maxWidth: .infinity, alignment: .center)

            Text(metricTitle)
                .font(.caption.weight(.semibold))
                .foregroundStyle(GymmiTheme.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(GymmiTheme.surfaceElevated)
                .clipShape(Capsule())
                .frame(maxWidth: .infinity, alignment: .center)

            if exercise?.allowsExternalWeight ?? true {
                Menu {
                    Button {
                        updateEntry(entryId) { $0.weightUnitRaw = WeightUnit.kg.rawValue }
                    } label: {
                        Label("Kilograms (kg)", systemImage: unit == .kg ? "checkmark" : "scalemass")
                    }
                    Button {
                        updateEntry(entryId) { $0.weightUnitRaw = WeightUnit.lb.rawValue }
                    } label: {
                        Label("Pounds (lb)", systemImage: unit == .lb ? "checkmark" : "scalemass")
                    }
                } label: {
                    HStack(spacing: 3) {
                        Text(exercise?.isDoubleWeight == true ? "\(unit.label) x2" : unit.label)
                            .font(.caption.weight(.semibold))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 8, weight: .bold))
                    }
                    .foregroundStyle(GymmiTheme.bronze)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(GymmiTheme.bronze.opacity(0.16))
                    .clipShape(Capsule())
                }
                .frame(maxWidth: .infinity, alignment: .center)
            } else {
                Text("BW")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(GymmiTheme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
            }

            Image(systemName: "checkmark")
                .font(.caption.weight(.bold))
                .foregroundStyle(GymmiTheme.textSecondary)
                .frame(width: 44, alignment: .center)
        }
    }

    private func workingSetNumber(in sets: [WorkoutSet], upTo index: Int) -> Int {
        var count = 0
        for i in 0...index where sets[i].kind != .warmup && sets[i].kind != .cooldown {
            count += 1
        }
        return max(1, count)
    }

    private func restDisplayString(set: WorkoutSet, entryDefaultRest: Int?) -> String {
        let secs = Int(set.restSeconds ?? Double(entryDefaultRest ?? workoutStore.defaultRestSeconds))
        return GymmiTheme.formatDuration(TimeInterval(secs))
    }

    private func boxedCellBackground(active: Bool) -> some View {
        RoundedRectangle(cornerRadius: 10, style: .continuous)
            .fill(active ? GymmiTheme.brandBlue.opacity(0.12) : GymmiTheme.surfaceElevated.opacity(0.55))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(GymmiTheme.border, lineWidth: 1)
            )
    }

    private func setTableRow(
        entryId: UUID,
        entryDefaultRest: Int?,
        set: WorkoutSet,
        displayNumber: Int,
        isActive: Bool,
        exercise: Exercise?,
        unit: WeightUnit
    ) -> some View {
        let metric = exercise?.primaryMetricValue ?? "reps"
        let setLabel = set.kind.badge ?? "\(displayNumber)"
        let setLabelColor: Color = {
            switch set.kind {
            case .warmup: return GymmiTheme.recoveryOrange
            case .cooldown: return GymmiTheme.brandBlue
            case .drop: return GymmiTheme.berry
            case .normal: return GymmiTheme.textPrimary
            }
        }()

        return HStack(spacing: 6) {
            Menu {
                ForEach(SetKind.allCases, id: \.self) { kind in
                    Button {
                        updateSet(entryId: entryId, setId: set.id) { $0.kind = kind }
                    } label: {
                        Label(kind.englishName, systemImage: set.kind == kind ? "checkmark" : "circle")
                    }
                }
                Divider()
                Button(role: .destructive) {
                    updateEntry(entryId) { $0.sets.removeAll { $0.id == set.id } }
                } label: {
                    Label("Delete Set", systemImage: "trash")
                }
            } label: {
                Text(setLabel)
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                    .foregroundStyle(setLabelColor)
                    .frame(width: 44, height: 42)
                    .background(boxedCellBackground(active: isActive))
            }

            Menu {
                ForEach([30, 45, 60, 90, 120, 180], id: \.self) { secs in
                    Button(GymmiTheme.formatDuration(TimeInterval(secs))) {
                        updateSet(entryId: entryId, setId: set.id) { $0.restSeconds = TimeInterval(secs) }
                    }
                }
            } label: {
                Text(restDisplayString(set: set, entryDefaultRest: entryDefaultRest))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(GymmiTheme.textPrimary)
                    .frame(maxWidth: .infinity, minHeight: 42)
                    .background(boxedCellBackground(active: isActive))
            }

            Group {
                if metric == "time" {
                    TextField("0", value: durationBinding(entryId: entryId, set: set), format: .number)
                        .keyboardType(.numberPad)
                } else if metric == "distance" {
                    TextField("0", value: distanceBinding(entryId: entryId, set: set), format: .number)
                        .keyboardType(.decimalPad)
                } else {
                    TextField("0", value: repsBinding(entryId: entryId, set: set), format: .number)
                        .keyboardType(.numberPad)
                }
            }
            .multilineTextAlignment(.center)
            .font(.subheadline.monospacedDigit().weight(.medium))
            .foregroundStyle(GymmiTheme.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 42)
            .background(boxedCellBackground(active: isActive))

            if exercise?.allowsExternalWeight ?? true {
                TextField("0", value: weightBinding(entryId: entryId, set: set, unit: unit), format: .number)
                    .keyboardType(exercise?.allowsNegativeWeight == true ? .numbersAndPunctuation : .decimalPad)
                    .multilineTextAlignment(.center)
                    .font(.subheadline.monospacedDigit().weight(.medium))
                    .foregroundStyle(GymmiTheme.textPrimary)
                    .frame(maxWidth: .infinity, minHeight: 42)
                    .background(boxedCellBackground(active: isActive))
            } else {
                Text("—")
                    .font(.subheadline)
                    .foregroundStyle(GymmiTheme.textTertiary)
                    .frame(maxWidth: .infinity, minHeight: 42)
                    .background(boxedCellBackground(active: isActive))
            }

            Button {
                toggleSetCompleted(entryId: entryId, setId: set.id)
            } label: {
                Image(systemName: "checkmark")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(set.completed ? GymmiTheme.recoveryGreen : GymmiTheme.textTertiary)
                    .frame(width: 44, height: 42)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(set.completed
                                  ? GymmiTheme.recoveryGreen.opacity(0.20)
                                  : (isActive ? GymmiTheme.brandBlue.opacity(0.12) : GymmiTheme.surfaceElevated.opacity(0.55)))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(set.completed ? GymmiTheme.recoveryGreen.opacity(0.5) : GymmiTheme.border, lineWidth: 1)
                            )
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 2)
    }

    private func setSummaryText(_ set: WorkoutSet, unit: WeightUnit) -> String {
        if let seconds = set.durationSeconds, seconds > 0, set.reps == 0 {
            return GymmiTheme.formatDuration(seconds)
        }
        if let meters = set.distanceMeters, meters > 0, set.reps == 0 {
            return workoutStore.distanceUnitValue.format(meters: meters)
        }
        return "\(unit.format(set.weightKg)) × \(set.reps)"
    }

    @ViewBuilder
    private func entryMenu(entry: WorkoutEntry) -> some View {
        let entryId = entry.id
        Menu {
            Button {
                selectOnWatch(entry)
            } label: {
                Label("Send to Apple Watch", systemImage: "applewatch")
            }
            Button {
                swapTarget = SwapTarget(id: entryId)
            } label: {
                Label("Swap Exercise", systemImage: "arrow.left.arrow.right")
            }
            Button {
                duplicateEntry(entryId)
            } label: {
                Label("Duplicate", systemImage: "plus.square.on.square")
            }
            Button {
                moveEntry(entryId, by: -1)
            } label: {
                Label("Move Up", systemImage: "arrow.up")
            }
            Button {
                moveEntry(entryId, by: 1)
            } label: {
                Label("Move Down", systemImage: "arrow.down")
            }
            Button {
                toggleSuperset(entryId)
            } label: {
                Label("Superset with Next", systemImage: "link")
            }
            Button(role: .destructive) {
                workout.entries.removeAll { $0.id == entryId }
                persistAndSendPlan()
            } label: {
                Label("Delete Exercise", systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(GymmiTheme.textTertiary)
                .frame(width: 28, height: 28)
                .contentShape(Rectangle())
        }
    }

    private func weightRange(exercise: Exercise?) -> ClosedRange<Double> {
        let maxDisplay = workoutStore.weightUnit.displayValue(kg: 500)
        if exercise?.allowsNegativeWeight == true {
            return (-workoutStore.weightUnit.displayValue(kg: 100))...maxDisplay
        }
        return 0...maxDisplay
    }

    private func weightLabel(set: WorkoutSet, exercise: Exercise?) -> String {
        if set.weightKg == 0 && (exercise?.allowsExternalWeight == false
            || (exercise?.defaultWeightKg ?? 0) == 0) {
            return hebrew ? "משקל גוף" : "BW"
        }
        let value = workoutStore.weightUnit.displayValue(kg: set.weightKg)
        let formatted = value.truncatingRemainder(dividingBy: 1) == 0
            ? "\(Int(value))"
            : String(format: "%.1f", value)
        var label = "\(formatted) \(workoutStore.weightUnit.label)"
        if exercise?.isDoubleWeight == true { label += " x2" }
        return label
    }

    // MARK: Set/entry mutations

    private func updateEntry(_ entryId: UUID, _ mutate: (inout WorkoutEntry) -> Void) {
        guard let idx = workout.entries.firstIndex(where: { $0.id == entryId }) else { return }
        mutate(&workout.entries[idx])
        persist()
    }

    private func updateSet(entryId: UUID, setId: UUID, _ mutate: (inout WorkoutSet) -> Void) {
        updateEntry(entryId) { entry in
            guard let idx = entry.sets.firstIndex(where: { $0.id == setId }) else { return }
            mutate(&entry.sets[idx])
        }
    }

    private func toggleSetCompleted(entryId: UUID, setId: UUID) {
        var completedNow = false
        var rest = workoutStore.defaultRestSeconds
        updateEntry(entryId) { entry in
            guard let idx = entry.sets.firstIndex(where: { $0.id == setId }) else { return }
            entry.sets[idx].completed.toggle()
            completedNow = entry.sets[idx].completed
            rest = entry.restSeconds
                ?? entry.sets[idx].restSeconds.map { Int($0) }
                ?? workoutStore.defaultRestSeconds
        }
        if completedNow {
            GymmiHaptics.impact()
            startRest(seconds: rest)
        }
    }

    private func addSet(to entryId: UUID, exercise: Exercise?) {
        updateEntry(entryId) { entry in
            if let last = entry.sets.last {
                var copy = last
                copy.id = UUID()
                copy.completed = false
                entry.sets.append(copy)
            } else if let exercise {
                entry.sets.append(workoutStore.prefillSet(
                    for: exercise, excludingWorkoutId: workout.id))
            } else {
                entry.sets.append(WorkoutSet(reps: 10))
            }
        }
    }

    private func addExercise(_ exercise: Exercise) {
        var entry = WorkoutEntry(
            exerciseSlug: exercise.slug,
            exerciseName: exercise.name,
            sets: (0..<3).map { _ in
                workoutStore.prefillSet(for: exercise, excludingWorkoutId: workout.id)
            })
        entry.volumeMultiplier = exercise.doubleWeightMultiplier
        workout.entries.append(entry)
        persistAndSendPlan()
        selectOnWatch(entry)
    }

    private func swapExercise(entryId: UUID, to exercise: Exercise) {
        updateEntry(entryId) { entry in
            let setCount = max(1, entry.sets.count)
            entry.exerciseSlug = exercise.slug
            entry.exerciseName = exercise.name
            entry.volumeMultiplier = exercise.doubleWeightMultiplier
            entry.sets = (0..<setCount).map { _ in
                workoutStore.prefillSet(for: exercise, excludingWorkoutId: workout.id)
            }
        }
        sendPlan()
    }

    private func duplicateEntry(_ entryId: UUID) {
        guard let idx = workout.entries.firstIndex(where: { $0.id == entryId }) else { return }
        var copy = workout.entries[idx]
        copy.id = UUID()
        copy.supersetId = nil
        copy.sets = copy.sets.map { set in
            var newSet = set
            newSet.id = UUID()
            newSet.completed = false
            return newSet
        }
        workout.entries.insert(copy, at: idx + 1)
        persistAndSendPlan()
    }

    private func moveEntry(_ entryId: UUID, by offset: Int) {
        guard let idx = workout.entries.firstIndex(where: { $0.id == entryId }) else { return }
        let target = idx + offset
        guard workout.entries.indices.contains(target) else { return }
        workout.entries.swapAt(idx, target)
        persistAndSendPlan()
    }

    private func toggleSuperset(_ entryId: UUID) {
        guard let idx = workout.entries.firstIndex(where: { $0.id == entryId }),
              idx + 1 < workout.entries.count else { return }
        if workout.entries[idx].supersetId != nil
            && workout.entries[idx].supersetId == workout.entries[idx + 1].supersetId {
            workout.entries[idx].supersetId = nil
            workout.entries[idx + 1].supersetId = nil
        } else {
            let groupId = UUID()
            workout.entries[idx].supersetId = groupId
            workout.entries[idx + 1].supersetId = groupId
        }
        persist()
    }

    // MARK: Bindings (unit-aware)

    private func weightBinding(entryId: UUID, set: WorkoutSet, unit: WeightUnit) -> Binding<Double> {
        Binding(
            get: {
                let raw = unit.displayValue(kg: currentSet(entryId, set.id)?.weightKg ?? set.weightKg)
                return (raw * 10).rounded() / 10
            },
            set: { newValue in
                updateSet(entryId: entryId, setId: set.id) {
                    $0.weightKg = unit.kg(fromDisplay: newValue)
                }
            })
    }

    private func repsBinding(entryId: UUID, set: WorkoutSet) -> Binding<Int> {
        Binding(
            get: { currentSet(entryId, set.id)?.reps ?? set.reps },
            set: { newValue in updateSet(entryId: entryId, setId: set.id) { $0.reps = newValue } })
    }

    private func durationBinding(entryId: UUID, set: WorkoutSet) -> Binding<Double> {
        Binding(
            get: { currentSet(entryId, set.id)?.durationSeconds ?? set.durationSeconds ?? 0 },
            set: { newValue in
                updateSet(entryId: entryId, setId: set.id) { $0.durationSeconds = newValue }
            })
    }

    private func distanceBinding(entryId: UUID, set: WorkoutSet) -> Binding<Double> {
        Binding(
            get: {
                workoutStore.distanceUnitValue.displayValue(
                    meters: currentSet(entryId, set.id)?.distanceMeters ?? set.distanceMeters ?? 0)
            },
            set: { newValue in
                updateSet(entryId: entryId, setId: set.id) {
                    $0.distanceMeters = workoutStore.distanceUnitValue.meters(fromEntry: newValue)
                }
            })
    }

    private func currentSet(_ entryId: UUID, _ setId: UUID) -> WorkoutSet? {
        workout.entries.first { $0.id == entryId }?.sets.first { $0.id == setId }
    }

    // MARK: Effort / finish

    private var effortSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(hebrew ? "מאמץ (RPE)" : "Effort (RPE)").font(.headline)
                Spacer()
                if let effort = workout.effort {
                    Text("\(effort)/10 · \(EffortScale.label(effort, hebrew: hebrew))")
                        .font(.caption.bold()).foregroundStyle(GymmiTheme.bronze)
                }
            }
            HStack(spacing: 6) {
                ForEach(1...10, id: \.self) { value in
                    Button {
                        workout.effort = workout.effort == value ? nil : value
                        persist()
                        GymmiHaptics.selection()
                    } label: {
                        Text("\(value)")
                            .font(.caption.bold().monospacedDigit())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(workout.effort == value
                                        ? GymmiTheme.brandBlue
                                        : GymmiTheme.surfaceElevated)
                            .foregroundStyle(workout.effort == value
                                             ? Color.white
                                             : GymmiTheme.textPrimary)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .gymmiCard()
    }

    private var finishSection: some View {
        VStack(spacing: 12) {
            if workout.finishedAt == nil {
                Button {
                    finishWorkout()
                } label: {
                    Text("Finish Workout")
                        .font(.headline)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(GymmiTheme.accent).foregroundStyle(.white).clipShape(Capsule())
                }
            }
            HStack(spacing: 10) {
                Button {
                    _ = workoutStore.saveAsTemplate(workout)
                    savedAsTemplate = true
                    GymmiHaptics.success()
                } label: {
                    Label(savedAsTemplate
                          ? (hebrew ? "נשמר כתבנית" : "Saved as Template")
                          : (hebrew ? "שמור כתבנית" : "Save as Template"),
                          systemImage: savedAsTemplate ? "checkmark" : "square.and.arrow.down")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity).padding(.vertical, 11)
                        .background(GymmiTheme.surface)
                        .foregroundStyle(GymmiTheme.brandBlue)
                        .clipShape(Capsule())
                }
                .disabled(savedAsTemplate)
                Button(role: .destructive) {
                    showDiscardConfirm = true
                } label: {
                    Label(hebrew ? "מחק" : "Discard", systemImage: "trash")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity).padding(.vertical, 11)
                        .background(GymmiTheme.surface)
                        .foregroundStyle(GymmiTheme.danger)
                        .clipShape(Capsule())
                }
            }
        }
    }

    // MARK: Side cards

    private var heartRateCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(hebrew ? "דופק ממוצע" : "Average Heart Rate")
                .font(.caption).foregroundStyle(GymmiTheme.textSecondary)
            if let avg = workout.realAverageHeartRate {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(Int(avg.rounded()))").font(.title2.monospacedDigit().bold())
                    Text("BPM").font(.subheadline.bold()).foregroundStyle(GymmiTheme.bronze)
                    if let maxHR = workout.realMaxHeartRate {
                        Text(hebrew ? "· מקס׳ \(Int(maxHR.rounded()))" : "· max \(Int(maxHR.rounded()))")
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
                    Text(hebrew
                         ? "אין דגימות דופק לאימון הזה, לכן אין גרף."
                         : "No heart-rate samples for this workout, so no graph.")
                        .font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                }
            } else {
                Label(hebrew ? "אין נתוני דופק לאימון הזה" : "No heart-rate data for this workout",
                      systemImage: "heart.slash")
                    .font(.subheadline).foregroundStyle(GymmiTheme.textSecondary)
                Text(hebrew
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
            Text(hebrew ? "אזורי דופק" : "Heart Rate Training Zones").font(.headline)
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
                Text(hebrew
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
            Text(hebrew ? "תבנית מקור" : "Source Template").font(.headline)
            HStack {
                Image(systemName: "list.bullet.rectangle.portrait.fill").foregroundStyle(GymmiTheme.brandBlue)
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
            Text(hebrew ? "התקדמות נפח" : "Volume Progression").font(.headline)
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(hebrew ? "שיא נפח" : "Max Volume").font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                    Text(workoutStore.weightUnit.format(maxVal)).font(.title3.monospacedDigit().bold())
                }
                Spacer()
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(Array(values.enumerated()), id: \.offset) { idx, val in
                        RoundedRectangle(cornerRadius: 4)
                            .fill(idx == values.count - 1 ? GymmiTheme.volumePurple : GymmiTheme.textPrimary.opacity(0.14))
                            .frame(width: 14, height: max(8, 52 * (val / maxVal)))
                    }
                }
            }
        }
        .gymmiCard()
    }

    // MARK: Persistence + watch

    private func persist() { workoutStore.update(workout) }

    private func persistAndSendPlan() {
        persist()
        sendPlan()
    }

    private func sendPlan() {
        let plan = workout.entries.map { entry in
            WatchExercise(
                slug: entry.exerciseSlug,
                name: entry.exerciseName,
                primaryMuscle: exerciseStore.exercise(slug: entry.exerciseSlug)?.primaryMuscles.first,
                targetReps: entry.sets.first?.reps,
                targetSets: entry.sets.count)
        }
        if !plan.isEmpty {
            phoneConnectivity.sendPlan(plan)
        }
    }

    private func selectOnWatch(_ entry: WorkoutEntry) {
        sendPlan()
        phoneConnectivity.sendSelectedExercise(WatchExercise(
            slug: entry.exerciseSlug,
            name: entry.exerciseName,
            primaryMuscle: exerciseStore.exercise(slug: entry.exerciseSlug)?.primaryMuscles.first,
            targetReps: entry.sets.first?.reps,
            targetSets: entry.sets.count))
    }
}

struct MuscleRecoveryView: View {
    @EnvironmentObject private var workoutStore: WorkoutStore
    @EnvironmentObject private var exerciseStore: ExerciseStore
    @State private var mode: RecoveryMode = .chart

    enum RecoveryMode: String, CaseIterable, Identifiable {
        case chart = "Chart"
        case mannequin = "Mannequin"
        var id: String { rawValue }
    }

    private var statuses: [MuscleRecoveryStatus] {
        workoutStore.recoveryStatuses(using: exerciseStore)
            .sorted { $0.recoveryFraction > $1.recoveryFraction }
    }

    private var freshCount: Int { statuses.filter { $0.recoveryFraction >= 0.90 }.count }
    private var recoveringCount: Int { statuses.count - freshCount }

    private var lastWorkoutLabel: String {
        guard let last = workoutStore.workouts.map(\.date).max() else { return "None" }
        let days = max(0, Calendar.current.dateComponents(
            [.day],
            from: Calendar.current.startOfDay(for: last),
            to: Calendar.current.startOfDay(for: Date())
        ).day ?? 0)
        if days == 0 { return "Today" }
        return days == 1 ? "1 Day" : "\(days) Days"
    }

    private var workedMuscles: Set<GymmiMuscleGroup> {
        Set(statuses.filter { $0.recoveryFraction < 0.95 }.map(\.muscle))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                HStack {
                    recoveryStat(icon: "calendar", color: GymmiTheme.textSecondary, value: lastWorkoutLabel, label: "LAST WORKOUT")
                    Spacer()
                    recoveryStat(icon: "heart.fill", color: GymmiTheme.recoveryGreen, value: "\(freshCount)", label: "FRESH")
                    Spacer()
                    recoveryStat(icon: "heart.fill", color: GymmiTheme.recoveryOrange, value: "\(recoveringCount)", label: "RECOVERING")
                }
                .gymmiCard()

                VStack(spacing: 18) {
                    Picker("", selection: $mode) {
                        ForEach(RecoveryMode.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)

                    if mode == .chart {
                        VStack(spacing: 14) {
                            ForEach(statuses) { status in
                                VStack(spacing: 6) {
                                    HStack {
                                        Text(status.muscle.displayName)
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(GymmiTheme.textPrimary)
                                        Spacer()
                                        Text("\(status.percentage)%")
                                            .font(.subheadline.monospacedDigit().weight(.semibold))
                                            .foregroundStyle(GymmiTheme.textSecondary)
                                    }
                                    GeometryReader { geo in
                                        ZStack(alignment: .leading) {
                                            Capsule().fill(GymmiTheme.textPrimary.opacity(0.08))
                                            Capsule()
                                                .fill(GymmiTheme.recoveryColor(status.recoveryFraction))
                                                .frame(width: max(8, geo.size.width * status.recoveryFraction))
                                        }
                                    }
                                    .frame(height: 6)
                                }
                            }
                        }
                    } else {
                        HStack(spacing: 16) {
                            AnatomicalMannequinView(isFront: true, trained: workedMuscles)
                                .frame(maxWidth: .infinity)
                                .frame(height: 360)
                            AnatomicalMannequinView(isFront: false, trained: workedMuscles)
                                .frame(maxWidth: .infinity)
                                .frame(height: 360)
                        }
                    }
                }
                .gymmiCard()
            }
            .padding()
        }
        .background(GymmiTheme.background)
        .navigationTitle("Muscle Recovery")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func recoveryStat(icon: String, color: Color, value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundStyle(color)
                Text(value)
                    .font(.headline.monospacedDigit().bold())
                    .foregroundStyle(GymmiTheme.textPrimary)
            }
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(GymmiTheme.textSecondary)
        }
    }
}

private struct SwapTarget: Identifiable {
    let id: UUID
}

private struct ExerciseDropDelegate: DropDelegate {
    let targetId: UUID
    @Binding var entries: [WorkoutEntry]
    @Binding var draggedId: UUID?
    let onMoved: () -> Void

    func performDrop(info: DropInfo) -> Bool {
        draggedId = nil
        onMoved()
        return true
    }

    func dropEntered(info: DropInfo) {
        guard let draggedId,
              draggedId != targetId,
              let fromIndex = entries.firstIndex(where: { $0.id == draggedId }),
              let toIndex = entries.firstIndex(where: { $0.id == targetId }) else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            entries.move(
                fromOffsets: IndexSet(integer: fromIndex),
                toOffset: toIndex > fromIndex ? toIndex + 1 : toIndex
            )
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }
}

struct WorkoutSummarySheet: View {
    @EnvironmentObject private var workoutStore: WorkoutStore
    @EnvironmentObject private var exerciseStore: ExerciseStore
    let workout: Workout
    var onDone: () -> Void
    var onKeepViewing: () -> Void

    private var estimatedCalories: Double {
        workoutStore.estimatedCalories(for: workout, exerciseStore: exerciseStore)
    }

    private var caloriesLabel: String {
        if let measured = workout.activeCalories, measured > 0 {
            return "\(Int(measured.rounded())) kcal"
        }
        if estimatedCalories > 0 {
            return "\(Int(estimatedCalories.rounded())) kcal"
        }
        return "0 kcal"
    }

    private var formattedDate: String {
        let df = DateFormatter()
        df.dateFormat = "EEEE, d MMM yyyy 'at' HH:mm"
        return df.string(from: workout.date)
    }

    private func exerciseSubtitle(_ entry: WorkoutEntry) -> String {
        let unit = entry.effectiveWeightUnit(default: workoutStore.weightUnit)
        let workingSets = entry.sets.filter { $0.completed }
        let sample = workingSets.first ?? entry.sets.first
        let setCount = workingSets.isEmpty ? entry.sets.count : workingSets.count
        var parts: [String] = ["\(setCount) \(setCount == 1 ? "Set" : "Sets")"]
        if let sample {
            if sample.reps > 0 {
                parts.append("\(sample.reps) Reps")
            } else if let secs = sample.durationSeconds, secs > 0 {
                parts.append(GymmiTheme.formatDuration(secs))
            } else if let meters = sample.distanceMeters, meters > 0 {
                parts.append(workoutStore.distanceUnitValue.format(meters: meters))
            }
            if sample.weightKg != 0 {
                parts.append(unit.format(sample.weightKg))
            }
        }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(workout.title)
                            .font(.largeTitle.bold())
                            .foregroundStyle(GymmiTheme.textPrimary)
                        Text(formattedDate)
                            .font(.subheadline)
                            .foregroundStyle(GymmiTheme.textSecondary)
                    }
                    .padding(.top, 8)

                    VStack(alignment: .leading, spacing: 22) {
                        statBlock(label: "Total Time", value: GymmiTheme.formatCompactDuration(workout.duration))

                        HStack(alignment: .top) {
                            statBlock(label: "Total Volume", value: workoutStore.weightUnit.format(workout.totalVolumeKg))
                            Spacer(minLength: 16)
                            statBlock(label: "Exercises", value: "\(workout.entries.count)", alignment: .trailing)
                                .fixedSize(horizontal: true, vertical: false)
                        }

                        HStack(alignment: .top) {
                            statBlock(label: "Calories", value: caloriesLabel)
                            Spacer(minLength: 16)
                            statBlock(label: "Sets", value: "\(workout.completedSets > 0 ? workout.completedSets : workout.totalSets)", alignment: .trailing)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(GymmiTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(GymmiTheme.border, lineWidth: 1)
                    )

                    if !workout.entries.isEmpty {
                        VStack(alignment: .leading, spacing: 14) {
                            ForEach(workout.entries) { entry in
                                HStack(spacing: 14) {
                                    ExerciseThumbnailView(slug: entry.exerciseSlug, size: 52, cornerRadius: 14)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(entry.exerciseName)
                                            .font(.headline)
                                            .foregroundStyle(GymmiTheme.textPrimary)
                                            .lineLimit(1)
                                        Text(exerciseSubtitle(entry))
                                            .font(.subheadline)
                                            .foregroundStyle(GymmiTheme.textSecondary)
                                    }
                                    Spacer()
                                }
                            }
                        }
                    }

                    Button(action: onKeepViewing) {
                        Text("Review Workout")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 17)
                            .background(GymmiTheme.bronze)
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }
                    .padding(.top, 4)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
            .background(GymmiTheme.background)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: onDone) {
                        Image(systemName: "xmark")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(GymmiTheme.textPrimary)
                            .frame(width: 34, height: 34)
                            .background(GymmiTheme.surfaceElevated)
                            .clipShape(Circle())
                    }
                }
            }
        }
        .interactiveDismissDisabled()
    }

    private func statBlock(label: String, value: String, alignment: HorizontalAlignment = .leading) -> some View {
        VStack(alignment: alignment, spacing: 4) {
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(GymmiTheme.textSecondary)
                .lineLimit(1)
            Text(value)
                .font(.title2.monospacedDigit().bold())
                .foregroundStyle(GymmiTheme.textPrimary)
                .lineLimit(1)
        }
    }
}
