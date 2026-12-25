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
                NavigationLink { ExerciseListView() } label: { row(icon: "magnifyingglass", title: workoutStore.preferHebrew ? "ספריית תרגילים" : "Exercises") }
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
                        workoutStore.preferHebrew ? "יעד שבועי: \(workoutStore.weeklyMinutesGoal) דק׳" : "Weekly Goal: \(workoutStore.weeklyMinutesGoal) min",
                        value: $workoutStore.weeklyMinutesGoal, in: 30...600, step: 10
                    )
                    Toggle(workoutStore.preferHebrew ? "שפה: עברית (RTL)" : "Language: Hebrew (RTL)", isOn: $workoutStore.preferHebrew)
                    Picker(workoutStore.preferHebrew ? "תחילת שבוע" : "Start Week On", selection: $workoutStore.startWeekOnSunday) {
                        Text(workoutStore.preferHebrew ? "ראשון" : "Sunday").tag(true)
                        Text(workoutStore.preferHebrew ? "שני" : "Monday").tag(false)
                    }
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
                        Label(workoutStore.preferHebrew ? "ייבא אימונים (Motra Excel / CSV)" : "Import Workouts (Motra Excel / CSV)", systemImage: "square.and.arrow.down")
                    }
                    if !importMessage.isEmpty {
                        Text(importMessage).font(.caption).foregroundStyle(GymmiTheme.accent)
                    }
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
                guard case .success(let urls) = result, let url = urls.first else { return }
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                guard let data = try? Data(contentsOf: url) else {
                    importMessage = workoutStore.preferHebrew ? "לא הצלחתי לקרוא את הקובץ." : "Could not read the file."
                    return
                }
                let isXLSX = url.pathExtension.lowercased() == "xlsx" || data.starts(with: [0x50, 0x4B])
                if isXLSX {
                    let slugByName = Dictionary(
                        exerciseStore.exercises.map { ($0.name.lowercased(), $0.slug) },
                        uniquingKeysWith: { first, _ in first })
                    do {
                        let result = try workoutStore.importMotraXLSX(data, exerciseSlugByName: slugByName)
                        importMessage = workoutStore.preferHebrew
                            ? "יובאו \(result.imported) אימונים (\(result.sets) סטים). דולגו \(result.skipped) שכבר היו ביומן."
                            : "Imported \(result.imported) workouts (\(result.sets) sets). Skipped \(result.skipped) already in the log."
                    } catch {
                        importMessage = error.localizedDescription
                    }
                } else if let content = String(data: data, encoding: .utf8) {
                    let count = workoutStore.importCSV(content)
                    importMessage = workoutStore.preferHebrew ? "יובאו \(count) אימונים." : "Imported \(count) workouts."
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

    var body: some View {
        List {
            ForEach(workoutStore.templates) { template in
                VStack(alignment: .leading, spacing: 4) {
                    Text(template.name).font(.headline)
                    Text("\(template.subtitle) · \(GymmiTheme.formatCompactDuration(TimeInterval(template.estimatedMinutes * 60)))")
                        .font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                }
            }
            .onDelete { offsets in
                for i in offsets { workoutStore.deleteTemplate(id: workoutStore.templates[i].id) }
            }
        }
        .scrollContentBackground(.hidden)
        .background(GymmiTheme.background)
        .navigationTitle(workoutStore.preferHebrew ? "תבניות" : "Templates")
    }
}
