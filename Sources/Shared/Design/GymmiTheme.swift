import SwiftUI

/// Dark athletic design system inspired by the reference screenshots.
public enum GymmiTheme {
    // Surfaces
    public static let background = Color(red: 0.08, green: 0.08, blue: 0.09)
    public static let surface = Color(red: 0.14, green: 0.14, blue: 0.15)
    public static let surfaceElevated = Color(red: 0.18, green: 0.18, blue: 0.20)
    public static let border = Color.white.opacity(0.06)

    // Accents
    public static let accent = Color(red: 0.71, green: 1.00, blue: 0.10)      // Electric lime (cardio / active)
    public static let accentBlue = Color(red: 0.24, green: 0.78, blue: 1.00)  // Auto-detect badge
    public static let generatePurple = Color(red: 0.51, green: 0.27, blue: 0.91) // Generate CTA
    public static let bronze = Color(red: 0.76, green: 0.58, blue: 0.41)      // Streak / Minutes / Stats labels
    public static let heartRed = Color(red: 0.95, green: 0.33, blue: 0.29)    // Heart rate chart
    public static let volumePurple = Color(red: 0.60, green: 0.36, blue: 0.96)

    // Status
    public static let danger = Color(red: 0.91, green: 0.25, blue: 0.20)
    public static let warning = Color(red: 0.96, green: 0.66, blue: 0.22)
    public static let success = Color(red: 0.29, green: 0.72, blue: 0.22)

    // Text
    public static let textPrimary = Color.white
    public static let textSecondary = Color.white.opacity(0.62)
    public static let textTertiary = Color.white.opacity(0.38)

    public static func recoveryColor(_ fraction: Double) -> Color {
        switch fraction {
        case 0.75...:
            return success
        case 0.45..<0.75:
            return warning
        default:
            return danger
        }
    }

    /// Subtle top background tint matching the active muscle gauge (forest green vs. deep crimson).
    public static func recoveryAmbientColor(_ fraction: Double) -> Color {
        switch fraction {
        case 0.75...:
            return Color(red: 0.08, green: 0.16, blue: 0.09)
        case 0.45..<0.75:
            return Color(red: 0.18, green: 0.13, blue: 0.06)
        default:
            return Color(red: 0.22, green: 0.08, blue: 0.07)
        }
    }

    public static func formatDuration(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    public static func formatCompactDuration(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }
}

public struct GymmiCardModifier: ViewModifier {
    var elevated: Bool = false

    public func body(content: Content) -> some View {
        content
            .padding(16)
            .background(elevated ? GymmiTheme.surfaceElevated : GymmiTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(GymmiTheme.border, lineWidth: 1)
            )
    }
}

public extension View {
    func gymmiCard(elevated: Bool = false) -> some View {
        modifier(GymmiCardModifier(elevated: elevated))
    }
}

public struct RestTimerRing: View {
    public let remaining: Int
    public let total: Int
    public var lineWidth: CGFloat = 8

    public init(remaining: Int, total: Int, lineWidth: CGFloat = 8) {
        self.remaining = remaining
        self.total = max(1, total)
        self.lineWidth = lineWidth
    }

    private var progress: Double {
        max(0, min(1, Double(remaining) / Double(total)))
    }

    public var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.12), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    GymmiTheme.accent,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.25), value: progress)
            Text(GymmiTheme.formatDuration(TimeInterval(remaining)))
                .font(.system(.title3, design: .rounded).monospacedDigit().weight(.bold))
                .foregroundStyle(GymmiTheme.textPrimary)
        }
    }
}
