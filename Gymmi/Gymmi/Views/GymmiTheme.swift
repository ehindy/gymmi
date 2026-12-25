import SwiftUI

/// Dark athletic design system + iPhone Duo adaptive layout helpers for Gymmi.
enum GymmiTheme {
    static let background = Color(red: 0.08, green: 0.08, blue: 0.09)
    static let surface = Color(red: 0.14, green: 0.14, blue: 0.15)
    static let surfaceElevated = Color(red: 0.18, green: 0.18, blue: 0.20)
    static let border = Color.white.opacity(0.06)

    static let accent = Color(red: 0.71, green: 1.00, blue: 0.10)
    static let accentBlue = Color(red: 0.24, green: 0.78, blue: 1.00)
    static let generatePurple = Color(red: 0.51, green: 0.27, blue: 0.91)
    static let bronze = Color(red: 0.76, green: 0.58, blue: 0.41)
    static let heartRed = Color(red: 0.95, green: 0.33, blue: 0.29)
    static let volumePurple = Color(red: 0.60, green: 0.36, blue: 0.96)

    static let danger = Color(red: 0.91, green: 0.25, blue: 0.20)
    static let warning = Color(red: 0.96, green: 0.66, blue: 0.22)
    static let success = Color(red: 0.29, green: 0.72, blue: 0.22)

    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.62)
    static let textTertiary = Color.white.opacity(0.38)

    static func recoveryColor(_ fraction: Double) -> Color {
        switch fraction {
        case 0.75...: return success
        case 0.45..<0.75: return warning
        default: return danger
        }
    }

    static func recoveryAmbientColor(_ fraction: Double) -> Color {
        switch fraction {
        case 0.75...: return Color(red: 0.08, green: 0.16, blue: 0.09)
        case 0.45..<0.75: return Color(red: 0.18, green: 0.13, blue: 0.06)
        default: return Color(red: 0.22, green: 0.08, blue: 0.07)
        }
    }

    static func formatDuration(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%02d:%02d", m, s)
    }

    static func formatCompactDuration(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval))
        let h = total / 3600
        let m = (total % 3600) / 60
        return h > 0 ? "\(h)h \(m)m" : "\(m)m"
    }
}

struct GymmiCardModifier: ViewModifier {
    var elevated: Bool = false

    func body(content: Content) -> some View {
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

extension View {
    func gymmiCard(elevated: Bool = false) -> some View {
        modifier(GymmiCardModifier(elevated: elevated))
    }
}

struct RestTimerRing: View {
    let remaining: Int
    let total: Int
    var lineWidth: CGFloat = 8

    private var progress: Double {
        max(0, min(1, Double(remaining) / Double(max(1, total))))
    }

    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.12), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(GymmiTheme.accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.25), value: progress)
            Text(GymmiTheme.formatDuration(TimeInterval(remaining)))
                .font(.system(.title3, design: .rounded).monospacedDigit().weight(.bold))
                .foregroundStyle(GymmiTheme.textPrimary)
        }
    }
}

/// Adaptive two-pane container for iPhone Duo (closed 5.4" outer, open 7.6" inner, half-folded).
struct GymmiDuoSplit<Primary: View, Secondary: View>: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    private let spacing: CGFloat
    private let primary: Primary
    private let secondary: Secondary

    init(
        spacing: CGFloat = 16,
        @ViewBuilder primary: () -> Primary,
        @ViewBuilder secondary: () -> Secondary
    ) {
        self.spacing = spacing
        self.primary = primary()
        self.secondary = secondary()
    }

    var body: some View {
        #if compiler(>=6.3)
        if #available(iOS 27.1, *) {
            ArrangementView {
                primary
            } secondary: {
                secondary
            }
            .arrangementStyle(.split)
        } else {
            fallbackLayout
        }
        #else
        fallbackLayout
        #endif
    }

    @ViewBuilder
    private var fallbackLayout: some View {
        if horizontalSizeClass == .regular {
            HStack(alignment: .top, spacing: spacing) {
                primary.frame(maxWidth: .infinity, alignment: .top)
                secondary.frame(maxWidth: .infinity, alignment: .top)
            }
        } else {
            VStack(spacing: spacing) {
                primary
                secondary
            }
        }
    }
}

enum GymmiAdaptiveGrid {
    static func columns(for horizontalSizeClass: UserInterfaceSizeClass?) -> [GridItem] {
        if horizontalSizeClass == .regular {
            return [GridItem(.adaptive(minimum: 280, maximum: 520), spacing: 14, alignment: .top)]
        }
        return [GridItem(.flexible(), spacing: 12)]
    }
}
