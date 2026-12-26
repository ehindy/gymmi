import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var workoutStore: WorkoutStore

    var body: some View {
        tabContent
            .environment(\.layoutDirection, .leftToRight)
            .tint(GymmiTheme.accent)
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

    /// 3 clean tabs: Workout, Trends, Account (Feed removed as requested).
    private var baseTabs: some View {
        TabView {
            WorkoutView()
                .tabItem {
                    Label("Workout", systemImage: "dumbbell.fill")
                }

            TrendsView()
                .tabItem {
                    Label("Trends", systemImage: "chart.bar.fill")
                }

            ProfileView()
                .tabItem {
                    Label("Account", systemImage: "person.crop.circle.fill")
                }
        }
    }
}
