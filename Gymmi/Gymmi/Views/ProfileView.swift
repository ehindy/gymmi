import SwiftUI
import UniformTypeIdentifiers

struct ProfileView: View {
    @EnvironmentObject private var workoutStore: WorkoutStore
    @EnvironmentObject private var phoneConnectivity: PhoneConnectivityManager

    @State private var showSettings = false
    @State private var showEditProfile = false
    @State private var draftName = ""
    @State private var draftHandle = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    profileHeaderCard
                    dashboardSection
                    moreSettingsSection
                }
                .padding()
            }
            .background(GymmiTheme.background)
            .navigationTitle(workoutStore.preferHebrew ? "חשבון" : "Account")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                }
            }
            .sheet(isPresented: $showSettings) { SettingsSheetView() }
            .sheet(isPresented: $showEditProfile) {
                NavigationStack {
                    Form {
                        TextField(workoutStore.preferHebrew ? "שם מלא" : "Display Name", text: $draftName)
                        TextField(workoutStore.preferHebrew ? "כינוי" : "Handle", text: $draftHandle)
                    }
                    .navigationTitle(workoutStore.preferHebrew ? "עריכת פרופיל" : "Edit Profile")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button(workoutStore.preferHebrew ? "ביטול" : "Cancel") { showEditProfile = false } }
                        ToolbarItem(placement: .confirmationAction) {
                            Button(workoutStore.preferHebrew ? "שמור" : "Save") {
                                workoutStore.profileDisplayName = draftName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Gymmi Athlete" : draftName
                                workoutStore.profileHandle = draftHandle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "@gymmi" : draftHandle
                                showEditProfile = false
                            }
                        }
                    }
                }
                .presentationDetents([.medium])
            }
        }
    }

    private var profileHeaderCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 16) {
                Circle().fill(GymmiTheme.surfaceElevated).frame(width: 72, height: 72)
                    .overlay(Image(systemName: "person.fill").font(.largeTitle).foregroundStyle(GymmiTheme.textSecondary))
                VStack(alignment: .leading, spacing: 4) {
                    Text(workoutStore.profileDisplayName).font(.title3.bold())
                    Text(workoutStore.profileHandle).font(.subheadline).foregroundStyle(GymmiTheme.textSecondary)
                }
                Spacer()
            }
            HStack(spacing: 28) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(workoutStore.preferHebrew ? "אימונים" : "Workouts").font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                    Text("\(workoutStore.workouts.count)").font(.title3.monospacedDigit().bold())
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(workoutStore.preferHebrew ? "רצף" : "Streak").font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                    Text("\(workoutStore.currentWeekStreak)w").font(.title3.monospacedDigit().bold()).foregroundStyle(GymmiTheme.bronze)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Apple Watch").font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                    HStack(spacing: 5) {
                        Circle().fill(phoneConnectivity.isWatchReachable ? GymmiTheme.success : GymmiTheme.textTertiary).frame(width: 8, height: 8)
                        Text(phoneConnectivity.isWatchReachable ? (workoutStore.preferHebrew ? "מחובר" : "Connected") : (workoutStore.preferHebrew ? "מוכן" : "Idle"))
                            .font(.subheadline.bold())
                    }
                }
            }
            Button {
                draftName = workoutStore.profileDisplayName
                draftHandle = workoutStore.profileHandle
                showEditProfile = true
            } label: {
                Text(workoutStore.preferHebrew ? "ערוך פרופיל" : "Edit Profile")
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(GymmiTheme.surfaceElevated).foregroundStyle(GymmiTheme.textPrimary).clipShape(Capsule())
            }
        }
        .gymmiCard()
    }

    private var dashboardSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(workoutStore.preferHebrew ? "לוח בקרה" : "Dashboard").font(.subheadline.weight(.semibold)).foregroundStyle(GymmiTheme.textSecondary).padding(.horizontal, 6)
            VStack(spacing: 0) {
                NavigationLink { WorkoutHistoryListView() } label: { row(icon: "dumbbell.fill", title: workoutStore.preferHebrew ? "אימונים" : "Workouts") }
                Divider().overlay(GymmiTheme.border)
                NavigationLink { WorkoutCalendarView() } label: { row(icon: "calendar", title: workoutStore.preferHebrew ? "לוח שנה" : "Calendar") }
                Divider().overlay(GymmiTheme.border)
                NavigationLink { TemplatesListView() } label: { row(icon: "list.clipboard.fill", title: workoutStore.preferHebrew ? "תבניות" : "Templates") }
                Divider().overlay(GymmiTheme.border)
                NavigationLink { ExerciseListView(embeddedInNavigationStack: true) } label: { row(icon: "magnifyingglass", title: "Exercises") }
            }
            .background(GymmiTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(GymmiTheme.border, lineWidth: 1))
        }
    }

    private var moreSettingsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(workoutStore.preferHebrew ? "הגדרות נוספות" : "More Settings").font(.subheadline.weight(.semibold)).foregroundStyle(GymmiTheme.textSecondary).padding(.horizontal, 6)
            VStack(spacing: 0) {
                Button { showSettings = true } label: { row(icon: "gearshape.fill", title: workoutStore.preferHebrew ? "הגדרות" : "Settings") }
            }
            .background(GymmiTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(GymmiTheme.border, lineWidth: 1))
        }
    }

    private func row(icon: String, title: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).foregroundStyle(GymmiTheme.textPrimary).frame(width: 24)
            Text(title).font(.body.weight(.medium)).foregroundStyle(GymmiTheme.textPrimary)
            Spacer()
            Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(GymmiTheme.textTertiary)
        }
        .padding(.horizontal, 16).padding(.vertical, 15).contentShape(Rectangle())
    }
}

struct SettingsSheetView: View {
    @EnvironmentObject private var workoutStore: WorkoutStore
    @EnvironmentObject private var exerciseStore: ExerciseStore
    @EnvironmentObject private var phoneConnectivity: PhoneConnectivityManager
    @ObservedObject private var restCuePlayer = RestCuePlayer.shared
    @Environment(\.dismiss) private var dismiss

    @AppStorage("serverBaseURL") private var serverBaseURL = ""
    @State private var healthStatus = ""
    @State private var showImporter = false
    @State private var importMessage = ""

    private var reminderTimeBinding: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(
                    bySettingHour: workoutStore.reminderHour,
                    minute: workoutStore.reminderMinute, second: 0,
                    of: Date()) ?? Date()
            },
            set: { newValue in
                let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                workoutStore.reminderHour = components.hour ?? 18
                workoutStore.reminderMinute = components.minute ?? 0
            })
    }

    var body: some View {
        NavigationStack {
            List {
                Section(workoutStore.preferHebrew ? "המכשירים שלך" : "Your Devices") {
                    HStack {
                        Label("Apple Watch", systemImage: "applewatch")
                        Spacer()
                        HStack(spacing: 6) {
                            Circle().fill(phoneConnectivity.isWatchReachable ? GymmiTheme.success : GymmiTheme.textTertiary).frame(width: 8, height: 8)
                            Text(phoneConnectivity.isWatchReachable ? (workoutStore.preferHebrew ? "מחובר" : "Connected") : (workoutStore.preferHebrew ? "מוכן" : "Ready"))
                                .font(.subheadline).foregroundStyle(GymmiTheme.textSecondary)
                        }
                    }
                    HStack {
                        Label("AirPods", systemImage: "airpodspro")
                        Spacer()
                        Text(workoutStore.preferHebrew ? "מערכת" : "System").font(.subheadline).foregroundStyle(GymmiTheme.textTertiary)
                    }
                }

                Section(workoutStore.preferHebrew ? "התאמה אישית" : "Personalize") {
                    Stepper(
                        "Weekly Goal: \(workoutStore.weeklyMinutesGoal) min",
                        value: $workoutStore.weeklyMinutesGoal, in: 30...600, step: 10
                    )
                    Picker("Start Week On", selection: $workoutStore.startWeekOnSunday) {
                        Text(workoutStore.preferHebrew ? "ראשון" : "Sunday").tag(true)
                        Text(workoutStore.preferHebrew ? "שני" : "Monday").tag(false)
                    }
                    Picker(workoutStore.preferHebrew ? "ערכת נושא" : "Theme", selection: $workoutStore.theme) {
                        Text(workoutStore.preferHebrew ? "מערכת" : "System").tag(AppTheme.system)
                        Text(workoutStore.preferHebrew ? "בהיר" : "Light").tag(AppTheme.light)
                        Text(workoutStore.preferHebrew ? "כהה" : "Dark").tag(AppTheme.dark)
                    }
                    Toggle(workoutStore.preferHebrew ? "רטט (Haptics)" : "Haptics",
                           isOn: $workoutStore.hapticsEnabled)
                }

                Section(workoutStore.preferHebrew ? "התראות" : "Notifications") {
                    Toggle(workoutStore.preferHebrew ? "תזכורת אימון יומית" : "Daily Workout Reminder",
                           isOn: $workoutStore.workoutReminderEnabled)
                    if workoutStore.workoutReminderEnabled {
                        DatePicker(
                            workoutStore.preferHebrew ? "שעת תזכורת" : "Reminder Time",
                            selection: reminderTimeBinding,
                            displayedComponents: .hourAndMinute)
                    }
                    Toggle(workoutStore.preferHebrew ? "אזעקת מנוחה" : "Rest Alarm",
                           isOn: $workoutStore.restAlarmEnabled)
                }

                Section(workoutStore.preferHebrew ? "הגדרות אימון" : "Workout Settings") {
                    Stepper(
                        workoutStore.preferHebrew ? "מנוחה ברירת מחדל: \(workoutStore.defaultRestSeconds) שנ׳" : "Default Rest: \(workoutStore.defaultRestSeconds)s",
                        value: $workoutStore.defaultRestSeconds, in: 30...300, step: 15
                    )
                    Toggle(
                        workoutStore.preferHebrew ? "צלילי טיימר מנוחה" : "Rest Timer Sounds",
                        isOn: $restCuePlayer.isEnabled
                    )
                    HStack {
                        Label(workoutStore.preferHebrew ? "יחידות משקל" : "Weight Units", systemImage: "scalemass.fill")
                        Spacer()
                        Picker("", selection: $workoutStore.weightUnit) {
                            Text("kg").tag(WeightUnit.kg)
                            Text("lb").tag(WeightUnit.lb)
                        }
                        .pickerStyle(.segmented).frame(width: 110)
                    }
                    HStack {
                        Label(workoutStore.preferHebrew ? "יחידות מרחק" : "Distance Units", systemImage: "ruler")
                        Spacer()
                        Picker("", selection: $workoutStore.distanceUnit) {
                            Text("Km").tag("Km")
                            Text("Mi").tag("Mi")
                        }
                        .pickerStyle(.segmented).frame(width: 110)
                    }
                }

                Section("Video server") {
                    TextField("https://your-server.example/", text: $serverBaseURL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Text("Base URL where you uploaded the exercise-assets folder. Leave empty to use the value in Config.swift.")
                        .font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                }

                Section(workoutStore.preferHebrew ? "נתונים ופרטיות" : "Data & Privacy") {
                    Button {
                        Task {
                            let ok = await HealthKitManager.shared.requestAuthorization()
                            healthStatus = ok ? (workoutStore.preferHebrew ? "גישה ל-Apple Health פעילה" : "Health access requested.") : (workoutStore.preferHebrew ? "Apple Health לא זמין" : "Health is not available on this device.")
                        }
                    } label: {
                        Label(workoutStore.preferHebrew ? "סנכרון Apple Health" : "Apple Health Sync", systemImage: "heart.fill")
                    }
                    if !healthStatus.isEmpty {
                        Text(healthStatus).font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                    }

                    ShareLink(item: workoutStore.exportWorkoutsCSV(), preview: SharePreview("gymmi_workouts.csv")) {
                        Label(workoutStore.preferHebrew ? "ייצא נתוני אימונים (CSV)" : "Export Workout Data", systemImage: "square.and.arrow.up")
                    }
                    Button { showImporter = true } label: {
                        Label(workoutStore.preferHebrew ? "ייבא אימונים (Excel / CSV)" : "Import Workouts (Excel / CSV)", systemImage: "square.and.arrow.down")
                    }
                    if !importMessage.isEmpty {
                        Text(importMessage).font(.caption).foregroundStyle(GymmiTheme.brandBlue)
                    }
                }

                Section(workoutStore.preferHebrew ? "אודות Gymmi" : "About Gymmi") {
                    LabeledContent(workoutStore.preferHebrew ? "גרסה" : "Version", value: "1.0")
                    LabeledContent(workoutStore.preferHebrew ? "תרגילים בספרייה" : "Library exercises",
                                   value: "\(exerciseStore.exercises.count)")
                    LabeledContent(workoutStore.preferHebrew ? "מועדפים" : "Favorites",
                                   value: "\(workoutStore.favoriteSlugs.count)")
                    LabeledContent(workoutStore.preferHebrew ? "מוחרגים" : "Excluded",
                                   value: "\(workoutStore.excludedSlugs.count)")
                    Text(workoutStore.preferHebrew
                         ? "זיהוי התרגיל בשעון משתמש במודל המוטמע (196 מחלקות). מיפוי שמות המחלקות לא שוחזר, לכן השעון מציג מספר מחלקה וביטחון."
                         : "Watch detection uses the embedded model (196 classes). The class-name mapping was not recoverable, so the watch shows class number and confidence.")
                        .font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(GymmiTheme.background)
            .navigationTitle(workoutStore.preferHebrew ? "הגדרות" : "Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                }
            }
            .fileImporter(isPresented: $showImporter,
                          allowedContentTypes: [.commaSeparatedText, .plainText, .spreadsheet,
                                                UTType(filenameExtension: "xlsx")].compactMap { $0 },
                          allowsMultipleSelection: false) { result in
                guard case .success(let urls) = result else {
                    if case .failure(let error) = result {
                        importMessage = error.localizedDescription
                    }
                    return
                }
                guard let url = urls.first else { return }
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                guard let data = try? Data(contentsOf: url) else {
                    importMessage = "Could not read the file."
                    return
                }
                let slugByName = Dictionary(
                    exerciseStore.exercises.map { ($0.name.lowercased(), $0.slug) },
                    uniquingKeysWith: { first, _ in first })
                let multBySlug = Dictionary(
                    exerciseStore.exercises.map { ($0.slug, $0.doubleWeightMultiplier) },
                    uniquingKeysWith: { first, _ in first })
                let isXLSX = url.pathExtension.lowercased() == "xlsx" || data.starts(with: [0x50, 0x4B])
                if isXLSX {
                    do {
                        let result = try workoutStore.importWorkoutXLSX(
                            data, exerciseSlugByName: slugByName, volumeMultiplierBySlug: multBySlug)
                        importMessage = "Imported \(result.imported) workouts (\(result.sets) sets). Skipped \(result.skipped) already in the log."
                    } catch {
                        importMessage = error.localizedDescription
                    }
                } else if let content = String(data: data, encoding: .utf8) {
                    let count = workoutStore.importCSV(
                        content, exerciseSlugByName: slugByName, volumeMultiplierBySlug: multBySlug)
                    importMessage = "Imported \(count) workouts."
                }
            }
        }
    }
}

struct WorkoutHistoryListView: View {
    @EnvironmentObject private var workoutStore: WorkoutStore

    var body: some View {
        List {
            if workoutStore.workouts.isEmpty {
                Text(workoutStore.preferHebrew ? "אין אימונים עדיין." : "No workouts yet.")
                    .foregroundStyle(GymmiTheme.textSecondary)
            }
            ForEach(workoutStore.workouts) { workout in
                NavigationLink {
                    WorkoutDetailView(workout: workout)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(workout.title).font(.headline)
                        Text("\(workout.date.formatted(date: .abbreviated, time: .shortened)) · \(workout.entries.count) exercises · \(workoutStore.weightUnit.format(workout.totalVolumeKg))")
                            .font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                    }
                }
            }
            .onDelete { offsets in
                offsets.map { workoutStore.workouts[$0] }.forEach(workoutStore.delete)
            }
        }
        .scrollContentBackground(.hidden)
        .background(GymmiTheme.background)
        .navigationTitle(workoutStore.preferHebrew ? "אימונים" : "Workouts")
    }
}

struct TemplatesListView: View {
    @EnvironmentObject private var workoutStore: WorkoutStore
    @EnvironmentObject private var exerciseStore: ExerciseStore
    @EnvironmentObject private var phoneConnectivity: PhoneConnectivityManager
    @State private var editingTemplate: WorkoutTemplate?
    @State private var creatingTemplate = false
    @State private var startedWorkout: Workout?

    private var hebrew: Bool { workoutStore.preferHebrew }

    var body: some View {
        List {
            if workoutStore.templates.isEmpty {
                Text(hebrew ? "אין תבניות עדיין. צור תבנית חדשה או שמור אימון כתבנית."
                            : "No templates yet. Create one or save a workout as a template.")
                    .foregroundStyle(GymmiTheme.textSecondary)
            }
            ForEach(workoutStore.templates) { template in
                Button {
                    let workout = workoutStore.startWorkout(
                        from: template, exerciseStore: exerciseStore)
                    sendPlan(workout)
                    startedWorkout = workout
                } label: {
                    HStack(spacing: 12) {
                        if let firstSlug = template.items.first?.exerciseSlug {
                            ExerciseThumbnailView(slug: firstSlug, size: 48)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(template.name).font(.headline)
                                .foregroundStyle(GymmiTheme.textPrimary)
                            Text("\(template.subtitle) · \(GymmiTheme.formatCompactDuration(TimeInterval(template.estimatedMinutes * 60))) · \(template.items.count) "
                                 + (hebrew ? "תרגילים" : "exercises"))
                                .font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                        }
                        Spacer()
                        Image(systemName: "play.circle.fill")
                            .foregroundStyle(GymmiTheme.brandBlue)
                    }
                }
                .buttonStyle(.plain)
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        workoutStore.deleteTemplate(id: template.id)
                    } label: {
                        Label(hebrew ? "מחק" : "Delete", systemImage: "trash")
                    }
                    Button {
                        editingTemplate = template
                    } label: {
                        Label(hebrew ? "ערוך" : "Edit", systemImage: "pencil")
                    }
                    .tint(GymmiTheme.brandBlue)
                    Button {
                        _ = workoutStore.duplicateTemplate(template)
                    } label: {
                        Label(hebrew ? "שכפל" : "Duplicate", systemImage: "plus.square.on.square")
                    }
                    .tint(GymmiTheme.berry)
                }
                .contextMenu {
                    Button {
                        editingTemplate = template
                    } label: {
                        Label(hebrew ? "ערוך תבנית" : "Edit Template", systemImage: "pencil")
                    }
                    Button {
                        _ = workoutStore.duplicateTemplate(template)
                    } label: {
                        Label(hebrew ? "שכפל תבנית" : "Duplicate Template", systemImage: "plus.square.on.square")
                    }
                    Button(role: .destructive) {
                        workoutStore.deleteTemplate(id: template.id)
                    } label: {
                        Label(hebrew ? "מחק תבנית" : "Delete Template", systemImage: "trash")
                    }
                }
            }
            .onDelete { offsets in
                let ids = offsets.map { workoutStore.templates[$0].id }
                for id in ids { workoutStore.deleteTemplate(id: id) }
            }
        }
        .scrollContentBackground(.hidden)
        .background(GymmiTheme.background)
        .navigationTitle(hebrew ? "התבניות שלי" : "My Templates")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { creatingTemplate = true } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(item: $editingTemplate) { template in
            TemplateEditorView(template: template) { saved in
                workoutStore.updateTemplate(saved)
                editingTemplate = nil
            }
        }
        .sheet(isPresented: $creatingTemplate) {
            TemplateEditorView(
                template: WorkoutTemplate(
                    name: hebrew ? "תבנית חדשה" : "New Template",
                    subtitle: "",
                    estimatedMinutes: 45,
                    items: [],
                    createdAt: Date())
            ) { saved in
                workoutStore.addTemplate(saved)
                creatingTemplate = false
            }
        }
        .sheet(item: $startedWorkout) { workout in
            NavigationStack {
                WorkoutDetailView(workout: workout)
            }
        }
    }

    private func sendPlan(_ workout: Workout) {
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
}

/// Create/edit a template: name, duration, exercises with target
/// sets/reps, reorder and delete.
struct TemplateEditorView: View {
    @EnvironmentObject private var workoutStore: WorkoutStore
    @Environment(\.dismiss) private var dismiss
    @State var template: WorkoutTemplate
    var onSave: (WorkoutTemplate) -> Void
    @State private var showingPicker = false

    private var hebrew: Bool { workoutStore.preferHebrew }

    var body: some View {
        NavigationStack {
            Form {
                Section(hebrew ? "פרטים" : "Details") {
                    TextField(hebrew ? "שם התבנית" : "Template name", text: $template.name)
                    TextField(hebrew ? "תיאור" : "Subtitle", text: $template.subtitle)
                    Stepper(
                        (hebrew ? "משך משוער: " : "Estimated: ")
                        + GymmiTheme.formatCompactDuration(TimeInterval(template.estimatedMinutes * 60)),
                        value: $template.estimatedMinutes, in: 10...180, step: 5)
                }
                Section(hebrew ? "תרגילים" : "Exercises") {
                    ForEach($template.items) { $item in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 10) {
                                ExerciseThumbnailView(slug: item.exerciseSlug, size: 40)
                                Text(item.exerciseName).font(.body.weight(.medium))
                            }
                            Stepper(
                                (hebrew ? "סטים: " : "Sets: ") + "\(item.targetSets)",
                                value: $item.targetSets, in: 1...10)
                            if item.targetSeconds != nil {
                                Stepper(
                                    "Seconds: \(item.targetSeconds ?? 45)",
                                    value: secondsBinding($item), in: 5...600, step: 5)
                            } else if item.targetDistanceMeters != nil {
                                Stepper(
                                    "Distance: \(Int(item.targetDistanceMeters ?? 40)) m",
                                    value: distanceBinding($item), in: 5...50000, step: 10)
                            } else {
                                Stepper(
                                    "Reps: \(item.targetReps)",
                                    value: $item.targetReps, in: 1...100)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { template.items.remove(atOffsets: $0) }
                    .onMove { template.items.move(fromOffsets: $0, toOffset: $1) }
                    Button {
                        showingPicker = true
                    } label: {
                        Label(hebrew ? "הוסף תרגיל" : "Add Exercise", systemImage: "plus")
                    }
                }
            }
            .navigationTitle(hebrew ? "עריכת תבנית" : "Edit Template")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(hebrew ? "ביטול" : "Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(hebrew ? "שמור" : "Save") { onSave(template) }
                        .disabled(template.name.trimmingCharacters(in: .whitespaces).isEmpty
                                  || template.items.isEmpty)
                }
                ToolbarItem(placement: .primaryAction) {
                    EditButton()
                }
            }
            .sheet(isPresented: $showingPicker) {
                ExerciseListView(onSelect: { exercise in
                    var item = WorkoutTemplateItem(
                        exerciseSlug: exercise.slug,
                        exerciseName: exercise.name,
                        targetSets: 3,
                        targetReps: exercise.isRepsPrimary ? 10 : 0)
                    if exercise.isTimePrimary { item.targetSeconds = 45 }
                    if exercise.isDistancePrimary { item.targetDistanceMeters = 40 }
                    template.items.append(item)
                    showingPicker = false
                })
            }
        }
    }

    private func secondsBinding(_ item: Binding<WorkoutTemplateItem>) -> Binding<Int> {
        Binding(
            get: { item.wrappedValue.targetSeconds ?? 45 },
            set: { item.wrappedValue.targetSeconds = $0 })
    }

    private func distanceBinding(_ item: Binding<WorkoutTemplateItem>) -> Binding<Double> {
        Binding(
            get: { item.wrappedValue.targetDistanceMeters ?? 40 },
            set: { item.wrappedValue.targetDistanceMeters = $0 })
    }
}
