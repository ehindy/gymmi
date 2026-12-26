import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var workoutStore: WorkoutStore
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var selectedTab: GymmiTab = .workout

    enum GymmiTab: String, CaseIterable, Identifiable {
        case workout
        case trends
        case account

        var id: String { rawValue }
        var title: String {
            switch self {
            case .workout: return "Workout"
            case .trends: return "Trends"
            case .account: return "Account"
            }
        }
        var systemImage: String {
            switch self {
            case .workout: return "dumbbell.fill"
            case .trends: return "chart.bar.fill"
            case .account: return "person.crop.circle.fill"
            }
        }
    }

    private var useSidebarRail: Bool {
        horizontalSizeClass == .regular || verticalSizeClass == .compact
    }

    var body: some View {
        Group {
            if useSidebarRail {
                sideRailLayout
            } else {
                baseTabs
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .tint(GymmiTheme.accent)
    }

    /// Side navigation rail for iPhone Duo / landscape / iPad.
    private var sideRailLayout: some View {
        HStack(spacing: 0) {
            VStack(spacing: 10) {
                ForEach(GymmiTab.allCases) { tab in
                    let isSelected = selectedTab == tab
                    Button {
                        selectedTab = tab
                    } label: {
                        VStack(spacing: 5) {
                            Image(systemName: tab.systemImage)
                                .font(.system(size: 19, weight: .semibold))
                            Text(tab.title)
                                .font(.caption2.weight(.semibold))
                        }
                        .frame(width: 68, height: 60)
                        .background(isSelected ? GymmiTheme.accent.opacity(0.18) : Color.clear)
                        .foregroundStyle(isSelected ? GymmiTheme.accent : GymmiTheme.textSecondary)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
            .padding(.top, 16)
            .padding(.horizontal, 8)
            .frame(maxHeight: .infinity)
            .background(GymmiTheme.surface)
            .overlay(alignment: .trailing) {
                Rectangle().fill(GymmiTheme.border).frame(width: 1)
            }

            Group {
                switch selectedTab {
                case .workout: WorkoutView()
                case .trends: TrendsView()
                case .account: ProfileView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    /// 3 clean tabs: Workout, Trends, Account.
    private var baseTabs: some View {
        TabView(selection: $selectedTab) {
            WorkoutView()
                .tabItem {
                    Label("Workout", systemImage: "dumbbell.fill")
                }
                .tag(GymmiTab.workout)

            TrendsView()
                .tabItem {
                    Label("Trends", systemImage: "chart.bar.fill")
                }
                .tag(GymmiTab.trends)

            ProfileView()
                .tabItem {
                    Label("Account", systemImage: "person.crop.circle.fill")
                }
                .tag(GymmiTab.account)
        }
    }
}
