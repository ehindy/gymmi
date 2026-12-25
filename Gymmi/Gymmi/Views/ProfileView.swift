import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var workoutStore: WorkoutStore
    @AppStorage("serverBaseURL") private var serverBaseURL = ""
    @State private var healthStatus = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Stats") {
                    LabeledContent("Workouts logged", value: "\(workoutStore.workouts.count)")
                    LabeledContent("Total volume",
                                   value: "\(workoutStore.workouts.reduce(0) { $0 + $1.totalVolumeKg }, specifier: "%.0f") kg")
                }
                Section("Video server") {
                    TextField("https://your-server.example/", text: $serverBaseURL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Text("Base URL where you uploaded the exercise-assets folder. Leave empty to use the value in Config.swift.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section("Apple Health") {
                    Button("Connect Apple Health") {
                        Task {
                            let ok = await HealthKitManager.shared.requestAuthorization()
                            healthStatus = ok ? "Health access requested." : "Health is not available on this device."
                        }
                    }
                    if !healthStatus.isEmpty {
                        Text(healthStatus).font(.caption).foregroundStyle(.secondary)
                    }
                }
                Section("About") {
                    LabeledContent("App", value: "Gymmi")
                    LabeledContent("Version", value: "1.0")
                }
            }
            .navigationTitle("Profile")
        }
    }
}
