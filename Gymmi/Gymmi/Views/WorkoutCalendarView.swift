import SwiftUI

struct WorkoutCalendarView: View {
    @EnvironmentObject private var workoutStore: WorkoutStore
    @State private var selectedWorkout: Workout?
    @State private var dayWorkoutsSheet: DayWorkouts?

    private struct DayWorkouts: Identifiable {
        let id = UUID()
        let date: Date
        let workouts: [Workout]
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    private var weekdayLabels: [String] {
        let sundayFirst = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
        return workoutStore.startWeekOnSunday
            ? sundayFirst
            : Array(sundayFirst.dropFirst()) + [sundayFirst[0]]
    }

    /// Months from the earliest logged workout (imported history can
    /// start long ago) through the current month, newest first.
    private var months: [Date] {
        let cal = Calendar.current
        let currentStart = cal.date(from: cal.dateComponents([.year, .month], from: Date())) ?? Date()
        let earliest = workoutStore.workouts.map(\.date).min() ?? Date()
        var earliestStart = cal.date(from: cal.dateComponents([.year, .month], from: earliest)) ?? currentStart
        // Cap at 36 months so a stray old date cannot explode the list.
        if let cap = cal.date(byAdding: .month, value: -35, to: currentStart), earliestStart < cap {
            earliestStart = cap
        }
        var result: [Date] = []
        var cursor = currentStart
        while cursor >= earliestStart {
            result.append(cursor)
            guard let previous = cal.date(byAdding: .month, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return result
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 28) {
                ForEach(months, id: \.self) { monthDate in
                    monthSection(for: monthDate)
                }
            }
            .padding()
        }
        .background(GymmiTheme.background)
        .navigationTitle(workoutStore.preferHebrew ? "לוח שנה" : "Calendar")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $selectedWorkout) { workout in
            WorkoutDetailView(workout: workout)
        }
        .sheet(item: $dayWorkoutsSheet) { day in
            NavigationStack {
                List(day.workouts) { workout in
                    NavigationLink {
                        WorkoutDetailView(workout: workout)
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(workout.title).font(.headline)
                            Text("\(workout.date.formatted(date: .omitted, time: .shortened)) · \(workout.entries.count) "
                                 + (workoutStore.preferHebrew ? "תרגילים" : "exercises")
                                 + " · \(workoutStore.weightUnit.format(workout.totalVolumeKg))")
                                .font(.caption).foregroundStyle(GymmiTheme.textSecondary)
                        }
                    }
                }
                .navigationTitle(day.date.formatted(date: .abbreviated, time: .omitted))
                .navigationBarTitleDisplayMode(.inline)
            }
            .presentationDetents([.medium, .large])
        }
    }

    private func monthSection(for monthDate: Date) -> some View {
        let cal = Calendar.current
        let df = DateFormatter()
        df.dateFormat = "MMMM yyyy"
        let range = cal.range(of: .day, in: .month, for: monthDate) ?? 1..<31
        // Weekday of the 1st: 1 = Sunday ... 7 = Saturday.
        let firstWeekday = cal.component(.weekday, from: monthDate)
        let leadingBlanks: Int
        if workoutStore.startWeekOnSunday {
            leadingBlanks = firstWeekday - 1
        } else {
            leadingBlanks = (firstWeekday + 5) % 7
        }

        return VStack(alignment: .leading, spacing: 14) {
            Text(df.string(from: monthDate))
                .font(.title3.bold())
                .foregroundStyle(GymmiTheme.textPrimary)

            HStack {
                ForEach(weekdayLabels, id: \.self) { label in
                    Text(label)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(GymmiTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(0..<leadingBlanks, id: \.self) { _ in
                    Color.clear.frame(height: 44)
                }
                ForEach(Array(range), id: \.self) { day in
                    if let date = cal.date(byAdding: .day, value: day - 1, to: monthDate) {
                        let dayWorkouts = workoutStore.workouts(on: date)
                        Button {
                            if dayWorkouts.count == 1 {
                                selectedWorkout = dayWorkouts[0]
                            } else if dayWorkouts.count > 1 {
                                dayWorkoutsSheet = DayWorkouts(date: date, workouts: dayWorkouts)
                            }
                        } label: {
                            CalendarDayBadge(
                                dayNumber: day,
                                workouts: dayWorkouts,
                                isToday: cal.isDateInToday(date),
                                size: 42
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(dayWorkouts.isEmpty)
                    }
                }
            }
        }
    }
}
