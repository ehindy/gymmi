import SwiftUI

struct MainTabView: View {
    @EnvironmentObject private var store: WorkoutStore
    @State private var selectedTab: Int = 0
    @State private var showActiveWorkout: Bool = false

    var body: some View {
        tabContent
            .fullScreenCover(isPresented: $showActiveWorkout) {
                ActiveWorkoutView()
            }
            .onReceive(NotificationCenter.default.publisher(for: .gymmiStartWorkoutShortcut)) { _ in
                if store.activeWorkout == nil {
                    store.startWorkout(title: store.preferHebrew ? "אימון כוח" : "Strength Workout")
                }
                showActiveWorkout = true
            }
            .onReceive(NotificationCenter.default.publisher(for: .gymmiEndWorkoutShortcut)) { _ in
                store.finishActiveWorkout()
                showActiveWorkout = false
            }
    }

    @ViewBuilder
    private var tabContent: some View {
        if #available(iOS 18.0, *) {
            baseTabs
                .tabViewStyle(.sidebarAdaptable)
        } else {
            baseTabs
        }
    }

    /// 3 clean tabs — Feed removed as requested.
    private var baseTabs: some View {
        TabView(selection: $selectedTab) {
            WorkoutHomeView(showActiveWorkout: $showActiveWorkout)
                .tabItem {
                    Label(store.preferHebrew ? "אימון" : "Workout", systemImage: "dumbbell.fill")
                }
                .tag(0)

            TrendsView()
                .tabItem {
                    Label(store.preferHebrew ? "טרנדים" : "Trends", systemImage: "chart.bar.fill")
                }
                .tag(1)

            AccountView()
                .tabItem {
                    Label(store.preferHebrew ? "חשבון" : "Account", systemImage: "person.crop.circle.fill")
                }
                .tag(2)
        }
    }
}

struct WorkoutHomeView: View {
    @EnvironmentObject private var store: WorkoutStore
    @Binding var showActiveWorkout: Bool

    @State private var selectedMuscleIndex: Int = 0
    @State private var showCalendar: Bool = false

    private var statuses: [MuscleRecoveryStatus] {
        store.recoveryStatuses
    }

    private var currentAmbientColor: Color {
        guard !statuses.isEmpty else { return GymmiTheme.recoveryAmbientColor(1.0) }
        let safeIdx = min(selectedMuscleIndex, statuses.count - 1)
        return GymmiTheme.recoveryAmbientColor(statuses[safeIdx].recoveryFraction)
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
            .navigationTitle(store.preferHebrew ? "אימון" : "Workout")
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    Button {
                        showCalendar = true
                    } label: {
                        Image(systemName: "calendar")
                    }
                    .accessibilityLabel(store.preferHebrew ? "לוח שנה" : "Calendar")

                    Button {
                        if store.activeWorkout == nil {
                            store.startWorkout(title: store.preferHebrew ? "אימון כוח" : "Strength Workout")
                        }
                        showActiveWorkout = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(store.preferHebrew ? "אימון חדש" : "New Workout")
                }
            }
            .navigationDestination(isPresented: $showCalendar) {
                WorkoutCalendarView()
            }
        }
    }

    // MARK: - Recovery Gauge Carousel
    private var muscleCarouselSection: some View {
        VStack(spacing: 10) {
            TabView(selection: $selectedMuscleIndex) {
                ForEach(Array(statuses.enumerated()), id: \.element.id) { index, status in
                    MuscleRecoveryGauge(status: status, preferHebrew: store.preferHebrew)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 290)

            // Custom minimal page indicator dots
            HStack(spacing: 8) {
                ForEach(0..<statuses.count, id: \.self) { index in
                    Circle()
                        .fill(index == selectedMuscleIndex ? Color.white : Color.white.opacity(0.25))
                        .frame(width: index == selectedMuscleIndex ? 7 : 5, height: index == selectedMuscleIndex ? 7 : 5)
                }
            }
        }
    }

    // MARK: - Empty Workout + Generate Pills
    private var actionButtonsRow: some View {
        HStack(spacing: 12) {
            Button {
                if store.activeWorkout == nil {
                    store.startWorkout(title: store.preferHebrew ? "אימון כוח" : "Strength Workout")
                }
                showActiveWorkout = true
            } label: {
                Text(
                    store.activeWorkout == nil
                        ? (store.preferHebrew ? "אימון ריק" : "Empty Workout")
                        : (store.preferHebrew ? "חזור לאימון" : "Resume")
                )
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.white)
                .foregroundStyle(Color.black)
                .clipShape(Capsule())
            }

            Button {
                // Smart workout generator hook using most recovered muscles
                let ready = statuses.filter { $0.recoveryFraction >= 0.8 }.prefix(2).map(\.muscle)
                let title = ready.isEmpty
                    ? (store.preferHebrew ? "אימון מותאם" : "Generated Workout")
                    : ready.map { store.preferHebrew ? $0.hebrewName : $0.displayName }.joined(separator: " + ")
                store.startWorkout(title: title)
                showActiveWorkout = true
            } label: {
                Label(store.preferHebrew ? "צור אימון" : "Generate", systemImage: "sparkles")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(GymmiTheme.generatePurple)
                    .foregroundStyle(Color.white)
                    .clipShape(Capsule())
            }
        }
    }

    // MARK: - My Week Calendar Teaser Card
    private var myWeekTeaserCard: some View {
        let dayLabels = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
        let weekDays = store.currentWeekDays
        let cal = Calendar.current

        return Button {
            showCalendar = true
        } label: {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text(store.preferHebrew ? "השבוע שלי" : "My Week")
                        .font(.headline)
                        .foregroundStyle(GymmiTheme.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.subheadline.bold())
                        .foregroundStyle(GymmiTheme.textSecondary)
                }

                HStack(spacing: 6) {
                    ForEach(Array(weekDays.enumerated()), id: \.offset) { idx, date in
                        let dayNum = cal.component(.day, from: date)
                        let dayWorkouts = store.workouts(on: date)
                        let isToday = cal.isDateInToday(date)

                        VStack(spacing: 6) {
                            CalendarDayBadge(
                                dayNumber: dayNum,
                                workouts: dayWorkouts,
                                isToday: isToday,
                                size: 38
                            )
                            Text(dayLabels[idx])
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(isToday ? Color.white : GymmiTheme.textSecondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }

                HStack(spacing: 20) {
                    HStack(spacing: 10) {
                        Image(systemName: "bolt.fill")
                            .font(.title3)
                            .foregroundStyle(GymmiTheme.bronze)
                        VStack(alignment: .leading, spacing: 1) {
                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                Text("\(store.currentWeekStreak)")
                                    .font(.title2.monospacedDigit().bold())
                                    .foregroundStyle(GymmiTheme.textPrimary)
                                Text(store.preferHebrew ? "שבועות" : "Weeks")
                                    .font(.subheadline)
                                    .foregroundStyle(GymmiTheme.textSecondary)
                            }
                            Text(store.preferHebrew ? "רצף נוכחי" : "current streak")
                                .font(.caption)
                                .foregroundStyle(GymmiTheme.textSecondary)
                        }
                    }

                    HStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .stroke(GymmiTheme.bronze, lineWidth: 5)
                                .frame(width: 36, height: 36)
                            Image(systemName: "bolt.fill")
                                .font(.caption.bold())
                                .foregroundStyle(GymmiTheme.bronze)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            HStack(alignment: .firstTextBaseline, spacing: 3) {
                                Text("\(store.weeklyActiveMinutes)")
                                    .font(.title2.monospacedDigit().bold())
                                    .foregroundStyle(GymmiTheme.textPrimary)
                                Text("/ \(store.weeklyMinutesGoal)")
                                    .font(.subheadline.monospacedDigit())
                                    .foregroundStyle(GymmiTheme.textSecondary)
                            }
                            Text(store.preferHebrew ? "דקות" : "minutes")
                                .font(.caption)
                                .foregroundStyle(GymmiTheme.textSecondary)
                        }
                    }
                    Spacer()
                }
            }
            .gymmiCard()
        }
        .buttonStyle(.plain)
    }

    // MARK: - My Templates Carousel
    private var templatesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(store.preferHebrew ? "התבניות שלי" : "My Templates")
                    .font(.title3.bold())
                    .foregroundStyle(GymmiTheme.textPrimary)
                Spacer()
                Text(store.preferHebrew ? "הכל" : "View All")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GymmiTheme.textSecondary)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(store.templates) { template in
                        Button {
                            store.startWorkout(from: template)
                            showActiveWorkout = true
                        } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                ZStack(alignment: .bottomLeading) {
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [Color.white.opacity(0.92), Color.white.opacity(0.75)],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                        .frame(width: 210, height: 220)
                                    Image(systemName: "figure.strengthtraining.traditional")
                                        .font(.system(size: 72, weight: .semibold))
                                        .foregroundStyle(Color.black.opacity(0.85))
                                        .frame(width: 210, height: 220, alignment: .center)
                                }

                                Text(template.name)
                                    .font(.headline)
                                    .foregroundStyle(GymmiTheme.textPrimary)
                                    .lineLimit(1)

                                Text(template.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(GymmiTheme.textSecondary)
                                    .lineLimit(1)

                                Text(GymmiTheme.formatCompactDuration(TimeInterval(template.estimatedMinutes * 60)))
                                    .font(.caption.monospacedDigit().bold())
                                    .foregroundStyle(GymmiTheme.bronze)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 5)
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

struct MetricTile: View {
    let title: String
    let value: String
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(GymmiTheme.textSecondary)
            Text(value)
                .font(.title3.monospacedDigit().bold())
                .foregroundStyle(accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .gymmiCard()
    }
}
