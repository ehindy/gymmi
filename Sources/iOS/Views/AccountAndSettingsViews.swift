import SwiftUI
import UniformTypeIdentifiers

/// Account tab matching `photo-5_2.png` and `photo-5.png`:
/// Profile card, Dashboard (Workouts / Calendar / Templates / Gyms), More Settings, and gear -> SettingsView.
struct AccountView: View {
    @EnvironmentObject private var store: WorkoutStore
    @EnvironmentObject private var syncService: WorkoutSyncService

    @State private var showSettings: Bool = false
    @State private var showEditProfile: Bool = false
    @State private var draftName: String = ""
    @State private var draftHandle: String = ""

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
            .navigationTitle(store.preferHebrew ? "חשבון" : "Account")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel(store.preferHebrew ? "הגדרות" : "Settings")
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .sheet(isPresented: $showEditProfile) {
                NavigationStack {
                    Form {
                        TextField(store.preferHebrew ? "שם מלא" : "Display Name", text: $draftName)
                        TextField(store.preferHebrew ? "כינוי" : "Handle", text: $draftHandle)
                    }
                    .navigationTitle(store.preferHebrew ? "עריכת פרופיל" : "Edit Profile")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(store.preferHebrew ? "ביטול" : "Cancel") { showEditProfile = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button(store.preferHebrew ? "שמור" : "Save") {
                                store.profileDisplayName = draftName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Gymmi Athlete" : draftName
                                store.profileHandle = draftHandle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "@gymmi" : draftHandle
                                store.save()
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
                Circle()
                    .fill(GymmiTheme.surfaceElevated)
                    .frame(width: 74, height: 74)
                    .overlay(
                        Image(systemName: "person.fill")
                            .font(.largeTitle)
                            .foregroundStyle(GymmiTheme.textSecondary)
                    )

                VStack(alignment: .leading, spacing: 4) {
                    Text(store.profileDisplayName)
                        .font(.title3.bold())
                        .foregroundStyle(GymmiTheme.textPrimary)
                    Text(store.profileHandle)
                        .font(.subheadline)
                        .foregroundStyle(GymmiTheme.textSecondary)
                }
                Spacer()
            }

            HStack(spacing: 28) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.preferHebrew ? "אימונים" : "Workouts")
                        .font(.caption)
                        .foregroundStyle(GymmiTheme.textSecondary)
                    Text("\(store.workouts.count)")
                        .font(.title3.monospacedDigit().bold())
                        .foregroundStyle(GymmiTheme.textPrimary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(store.preferHebrew ? "רצף" : "Streak")
                        .font(.caption)
                        .foregroundStyle(GymmiTheme.textSecondary)
                    Text("\(store.currentWeekStreak)w")
                        .font(.title3.monospacedDigit().bold())
                        .foregroundStyle(GymmiTheme.bronze)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Apple Watch")
                        .font(.caption)
                        .foregroundStyle(GymmiTheme.textSecondary)
                    HStack(spacing: 5) {
                        Circle()
                            .fill(syncService.isReachable ? GymmiTheme.success : GymmiTheme.textTertiary)
                            .frame(width: 8, height: 8)
                        Text(syncService.isReachable ? (store.preferHebrew ? "מחובר" : "Connected") : (store.preferHebrew ? "לא מקוון" : "Idle"))
                            .font(.subheadline.bold())
                            .foregroundStyle(GymmiTheme.textPrimary)
                    }
                }
            }

            HStack(spacing: 10) {
                Button {
                    draftName = store.profileDisplayName
                    draftHandle = store.profileHandle
                    showEditProfile = true
                } label: {
                    Text(store.preferHebrew ? "ערוך פרופיל" : "Edit Profile")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(GymmiTheme.surfaceElevated)
                        .foregroundStyle(GymmiTheme.textPrimary)
                        .clipShape(Capsule())
                }

                Button {
                    draftName = store.profileDisplayName
                    draftHandle = store.profileHandle
                    showEditProfile = true
                } label: {
                    Image(systemName: "pencil")
                        .font(.subheadline.bold())
                        .frame(width: 44, height: 44)
                        .background(GymmiTheme.surfaceElevated)
                        .foregroundStyle(GymmiTheme.textPrimary)
                        .clipShape(Circle())
                }
            }
        }
        .gymmiCard()
    }

    private var dashboardSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(store.preferHebrew ? "לוח בקרה" : "Dashboard")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(GymmiTheme.textSecondary)
                .padding(.horizontal, 6)

            VStack(spacing: 0) {
                NavigationLink {
                    WorkoutHistoryListView()
                } label: {
                    accountRow(icon: "dumbbell.fill", title: store.preferHebrew ? "אימונים" : "Workouts")
                }
                Divider().overlay(GymmiTheme.border)

                NavigationLink {
                    WorkoutCalendarView()
                } label: {
                    accountRow(icon: "calendar", title: store.preferHebrew ? "לוח שנה" : "Calendar")
                }
                Divider().overlay(GymmiTheme.border)

                NavigationLink {
                    TemplatesListView()
                } label: {
                    accountRow(icon: "list.clipboard.fill", title: store.preferHebrew ? "תבניות" : "Templates")
                }
                Divider().overlay(GymmiTheme.border)

                NavigationLink {
                    GymsPlaceholderView()
                } label: {
                    accountRow(icon: "building.2.fill", title: store.preferHebrew ? "חדרי כושר" : "Gyms")
                }
            }
            .background(GymmiTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(GymmiTheme.border, lineWidth: 1))
        }
    }

    private var moreSettingsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(store.preferHebrew ? "הגדרות נוספות" : "More Settings")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(GymmiTheme.textSecondary)
                .padding(.horizontal, 6)

            VStack(spacing: 0) {
                Button {
                    showSettings = true
                } label: {
                    accountRow(icon: "heart.text.square.fill", title: store.preferHebrew ? "פרופיל כושר" : "Fitness Profile")
                }
                Divider().overlay(GymmiTheme.border)

                Button {
                    showSettings = true
                } label: {
                    accountRow(icon: "gearshape.fill", title: store.preferHebrew ? "הגדרות" : "Settings")
                }
            }
            .background(GymmiTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(GymmiTheme.border, lineWidth: 1))
        }
    }

    private func accountRow(icon: String, title: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(GymmiTheme.textPrimary)
                .frame(width: 24)
            Text(title)
                .font(.body.weight(.medium))
                .foregroundStyle(GymmiTheme.textPrimary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(GymmiTheme.textTertiary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 15)
        .contentShape(Rectangle())
    }
}

/// Settings modal matching `photo-6.png`, `photo-7.png`, `photo-8.png`, `photo-9.png`
/// (without commercial Motra subscription/feedback/legal bloat).
struct SettingsView: View {
    @EnvironmentObject private var store: WorkoutStore
    @EnvironmentObject private var healthKit: HealthKitManager
    @EnvironmentObject private var syncService: WorkoutSyncService
    @ObservedObject private var restCuePlayer = RestCuePlayer.shared
    @Environment(\.dismiss) private var dismiss

    @State private var showImporter = false
    @State private var statusMessage: String?

    var body: some View {
        NavigationStack {
            List {
                // Your Devices (`photo-6.png`)
                Section(store.preferHebrew ? "המכשירים שלך" : "Your Devices") {
                    HStack {
                        Label("Apple Watch", systemImage: "applewatch")
                        Spacer()
                        HStack(spacing: 6) {
                            Circle()
                                .fill(syncService.isReachable ? GymmiTheme.success : GymmiTheme.textTertiary)
                                .frame(width: 8, height: 8)
                            Text(syncService.isReachable ? (store.preferHebrew ? "מחובר" : "Connected") : (store.preferHebrew ? "ממתין" : "Ready"))
                                .font(.subheadline)
                                .foregroundStyle(GymmiTheme.textSecondary)
                        }
                    }
                    HStack {
                        Label("AirPods", systemImage: "airpodspro")
                        Spacer()
                        Text(store.preferHebrew ? "מערכת" : "System")
                            .font(.subheadline)
                            .foregroundStyle(GymmiTheme.textTertiary)
                    }
                }

                // Personalize (`photo-7.png`)
                Section(store.preferHebrew ? "התאמה אישית" : "Personalize") {
                    Stepper(
                        store.preferHebrew ? "יעד שבועי: \(store.weeklyMinutesGoal) דק׳" : "Weekly Goal: \(store.weeklyMinutesGoal) min",
                        value: $store.weeklyMinutesGoal,
                        in: 30...600,
                        step: 10
                    )
                    .onChange(of: store.weeklyMinutesGoal) { _, _ in store.save() }

                    Toggle(store.preferHebrew ? "שפה: עברית (RTL)" : "Language: Hebrew (RTL)", isOn: $store.preferHebrew)
                        .onChange(of: store.preferHebrew) { _, _ in store.save() }

                    Picker(store.preferHebrew ? "תחילת שבוע" : "Start Week On", selection: $store.startWeekOnSunday) {
                        Text(store.preferHebrew ? "ראשון" : "Sunday").tag(true)
                        Text(store.preferHebrew ? "שני" : "Monday").tag(false)
                    }
                    .onChange(of: store.startWeekOnSunday) { _, _ in store.save() }
                }

                // Workout Settings (`photo-7.png` / `photo-8.png`)
                Section(store.preferHebrew ? "הגדרות אימון" : "Workout Settings") {
                    Stepper(
                        store.preferHebrew ? "מנוחה ברירת מחדל: \(store.defaultRestSeconds) שנ׳" : "Default Rest: \(store.defaultRestSeconds)s",
                        value: $store.defaultRestSeconds,
                        in: 30...300,
                        step: 15
                    )
                    .onChange(of: store.defaultRestSeconds) { _, _ in store.save() }

                    Toggle(
                        store.preferHebrew ? "צלילי טיימר מנוחה" : "Rest Timer Sounds",
                        isOn: $restCuePlayer.isEnabled
                    )

                    HStack {
                        Label(store.preferHebrew ? "יחידות משקל" : "Weight Units", systemImage: "scalemass.fill")
                        Spacer()
                        Picker("", selection: $store.weightUnit) {
                            Text("kg").tag(WeightUnit.kg)
                            Text("lb").tag(WeightUnit.lb)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 110)
                        .onChange(of: store.weightUnit) { _, _ in store.save() }
                    }

                    HStack {
                        Label(store.preferHebrew ? "יחידות מרחק" : "Distance Units", systemImage: "ruler")
                        Spacer()
                        Picker("", selection: $store.distanceUnit) {
                            Text("Km").tag("Km")
                            Text("Mi").tag("Mi")
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 110)
                        .onChange(of: store.distanceUnit) { _, _ in store.save() }
                    }
                }

                // Data & Privacy (`photo-8.png`)
                Section(store.preferHebrew ? "נתונים ופרטיות" : "Data & Privacy") {
                    Button {
                        Task { await healthKit.requestAuthorization() }
                    } label: {
                        HStack {
                            Label(store.preferHebrew ? "סנכרון Apple Health" : "Apple Health Sync", systemImage: "heart.fill")
                            Spacer()
                            if healthKit.isAuthorized {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(GymmiTheme.success)
                            }
                        }
                    }

                    ShareLink(
                        item: store.exportWorkoutsCSV(),
                        preview: SharePreview("gymmi_workouts.csv")
                    ) {
                        Label(store.preferHebrew ? "ייצא נתוני אימונים (CSV)" : "Export Workout Data", systemImage: "square.and.arrow.up")
                    }

                    Button {
                        showImporter = true
                    } label: {
                        Label(store.preferHebrew ? "ייבא נתוני אימונים (Motra CSV)" : "Import Workout Data", systemImage: "square.and.arrow.down")
                    }
                }

                if let statusMessage {
                    Section {
                        Text(statusMessage)
                            .font(.subheadline)
                            .foregroundStyle(GymmiTheme.accent)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(GymmiTheme.background)
            .navigationTitle(store.preferHebrew ? "הגדרות" : "Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.commaSeparatedText, .plainText],
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    let accessed = url.startAccessingSecurityScopedResource()
                    defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                    if let content = try? String(contentsOf: url, encoding: .utf8) {
                        let summary = store.importMotraCSV(content)
                        statusMessage = store.preferHebrew
                            ? "יובאו \(summary.workouts.count) אימונים (\(summary.importedSetsCount) סטים)."
                            : "Imported \(summary.workouts.count) workouts (\(summary.importedSetsCount) sets)."
                    }
                case .failure(let error):
                    statusMessage = error.localizedDescription
                }
            }
        }
    }
}

struct WorkoutHistoryListView: View {
    @EnvironmentObject private var store: WorkoutStore

    var body: some View {
        List {
            if store.workouts.isEmpty {
                ContentUnavailableView(
                    store.preferHebrew ? "אין אימונים עדיין" : "No Workouts Yet",
                    systemImage: "dumbbell",
                    description: Text(store.preferHebrew ? "התחל אימון או ייבא היסטוריה מ-Motra בהגדרות." : "Start a workout or import your Motra CSV in Settings.")
                )
                .listRowBackground(Color.clear)
            } else {
                ForEach(store.workouts) { workout in
                    NavigationLink {
                        WorkoutDetailView(workout: workout)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(workout.title)
                                .font(.headline)
                            HStack(spacing: 12) {
                                Text(workout.startedAt, style: .date)
                                Text(GymmiTheme.formatCompactDuration(workout.duration))
                                Text(store.weightUnit.format(workout.totalVolumeKg))
                            }
                            .font(.caption)
                            .foregroundStyle(GymmiTheme.textSecondary)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(GymmiTheme.background)
        .navigationTitle(store.preferHebrew ? "אימונים" : "Workouts")
    }
}

struct TemplatesListView: View {
    @EnvironmentObject private var store: WorkoutStore

    var body: some View {
        List {
            ForEach(store.templates) { template in
                VStack(alignment: .leading, spacing: 4) {
                    Text(template.name)
                        .font(.headline)
                    Text("\(template.subtitle) • \(GymmiTheme.formatCompactDuration(TimeInterval(template.estimatedMinutes * 60)))")
                        .font(.caption)
                        .foregroundStyle(GymmiTheme.textSecondary)
                }
                .padding(.vertical, 4)
            }
            .onDelete { offsets in
                for index in offsets {
                    store.deleteTemplate(id: store.templates[index].id)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(GymmiTheme.background)
        .navigationTitle(store.preferHebrew ? "תבניות" : "Templates")
    }
}

struct GymsPlaceholderView: View {
    @EnvironmentObject private var store: WorkoutStore

    var body: some View {
        ContentUnavailableView(
            store.preferHebrew ? "חדרי כושר" : "Gyms",
            systemImage: "building.2.fill",
            description: Text(store.preferHebrew ? "כאן תוכל לשמור פרופילי ציוד לפי חדר כושר." : "Manage equipment profiles for each gym you train at.")
        )
        .background(GymmiTheme.background)
        .navigationTitle(store.preferHebrew ? "חדרי כושר" : "Gyms")
    }
}
