import SwiftUI

struct WorkoutCalendarView: View {
    @EnvironmentObject private var workoutStore: WorkoutStore
    @State private var selectedWorkout: Workout?

    private let weekdayLabels = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    private var months: [Date] {
        let cal = Calendar.current
        let currentStart = cal.date(from: cal.dateComponents([.year, .month], from: Date())) ?? Date()
        return (-5...0).compactMap { cal.date(byAdding: .month, value: $0, to: currentStart) }.reversed()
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
    }

    private func monthSection(for monthDate: Date) -> some View {
        let cal = Calendar.current
        let df = DateFormatter()
        df.dateFormat = "MMMM yyyy"
        let range = cal.range(of: .day, in: .month, for: monthDate) ?? 1..<31
        let firstWeekday = cal.component(.weekday, from: monthDate)
        let leadingBlanks = max(0, firstWeekday - 1)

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
                            if let first = dayWorkouts.first { selectedWorkout = first }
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
