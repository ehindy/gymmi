import SwiftUI

/// פיד חברתי — שלד עם תוכן לדוגמה עד חיבור Backend.
struct FeedView: View {
    private let posts: [(name: String, title: String, detail: String)] = [
        ("Gymmi Team", "Welcome to Gymmi", "Your training, tracked automatically."),
        ("Gymmi Team", "Tip: progressive overload", "Add a little weight or one more rep each week."),
        ("Gymmi Team", "Recovery matters", "Sleep 7-9 hours to grow stronger.")
    ]

    var body: some View {
        NavigationStack {
            List(posts, id: \.title) { post in
                VStack(alignment: .leading, spacing: 6) {
                    Text(post.name).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    Text(post.title).font(.headline)
                    Text(post.detail).foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            .navigationTitle("Feed")
        }
    }
}
