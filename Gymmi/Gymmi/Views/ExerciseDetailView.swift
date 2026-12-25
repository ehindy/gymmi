import SwiftUI
import AVKit

struct ExerciseDetailView: View {
    @EnvironmentObject private var store: ExerciseStore
    @EnvironmentObject private var workoutStore: WorkoutStore
    let exercise: Exercise
    @State private var player: AVPlayer?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                videoSection
                Text(exercise.name).font(.title2.bold())
                if !exercise.alternativeNames.isEmpty {
                    Text("Also known as: " + exercise.alternativeNames.joined(separator: ", "))
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                section("Primary muscles", exercise.primaryMuscles)
                section("Secondary muscles", exercise.secondaryMuscles)
                section("Equipment", exercise.equipment)
                section("Tags", exercise.tags)
                if let lbs = exercise.defaultWeightLbs, lbs > 0 {
                    LabeledContent("Default weight", value: "\(lbs) lbs")
                }
                if let metric = exercise.primaryMetric {
                    LabeledContent("Tracked by", value: metric.capitalized)
                }
            }
            .padding()
        }
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { preparePlayer() }
        .onDisappear { player?.pause() }
    }

    @ViewBuilder
    private var videoSection: some View {
        if let player {
            VideoPlayer(player: player)
                .aspectRatio(9 / 16, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 16))
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: 16).fill(Color.secondary.opacity(0.15))
                VStack(spacing: 8) {
                    Image(systemName: "play.slash").font(.largeTitle)
                    Text(store.hasVideo(exercise)
                         ? (workoutStore.preferHebrew ? "הגדר כתובת שרת בפרופיל כדי להזרים את הסרטון." : "Set your server URL in Profile to stream this video.")
                         : (workoutStore.preferHebrew
                            ? "אין וידאו לתרגיל הזה. הוא אחד מ־88 התרגילים בספרייה שלא היה להם סרטון בשרת המקורי."
                            : "No video for this exercise. It is one of the 88 library exercises that had no video on the original server."))
                        .font(.subheadline).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            }
            .aspectRatio(9 / 16, contentMode: .fit)
        }
    }

    private func preparePlayer() {
        guard Config.isServerConfigured,
              let path = store.videoPaths[exercise.slug],
              let url = VideoURLBuilder.masterURL(relativePath: path) else { return }
        player = AVPlayer(url: url)
    }

    @ViewBuilder
    private func section(_ title: String, _ values: [String]) -> some View {
        if !values.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.headline)
                Text(values.map { Exercise.displayName(for: $0) }.joined(separator: ", "))
                    .foregroundStyle(.secondary)
            }
        }
    }
}
