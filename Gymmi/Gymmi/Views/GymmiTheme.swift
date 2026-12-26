import SwiftUI

/// Design system (design tokens, audit B) + iPhone Duo adaptive
/// layout helpers for Gymmi.
enum GymmiTheme {
    // Design tokens from the design catalog (audit B).
    // Brand blue #4583D4; light bg #F4F4F4 / card #FFFFFF / grouped
    // secondary #F6F6F6; dark bg #1C1C1E / grouped #2C2C2E / elevated
    // #3A3A3C; berry (Pro purple) #713BB5; neon #A1ED00 / dark #A5FF01.
    static let brandBlue = Color(red: 0x45 / 255, green: 0x83 / 255, blue: 0xD4 / 255)
    static let berry = Color(red: 0x71 / 255, green: 0x3B / 255, blue: 0xB5 / 255)
    static let neon = dynamic(
        light: (0xA1, 0xED, 0x00), dark: (0xA5, 0xFF, 0x01))

    static let background = dynamic(
        light: (0xF4, 0xF4, 0xF4), dark: (0x1C, 0x1C, 0x1E))
    static let surface = dynamic(
        light: (0xFF, 0xFF, 0xFF), dark: (0x2C, 0x2C, 0x2E))
    static let surfaceElevated = dynamic(
        light: (0xF6, 0xF6, 0xF6), dark: (0x3A, 0x3A, 0x3C))
    static let border = dynamic(
        light: (0x3C, 0x3C, 0x43), dark: (0xEB, 0xEB, 0xF5)).opacity(0.14)

    static let bronze = dynamic(
        light: (0x9B, 0x6F, 0x4E), dark: (0xC6, 0x95, 0x6B))
    static let accent = bronze
    static let accentBlue = brandBlue
    static let generatePurple = berry
    static let heartRed = Color(red: 0xE0 / 255, green: 0x57 / 255, blue: 0x4F / 255)
    static let volumePurple = Color(red: 0xAF / 255, green: 0x52 / 255, blue: 0xDE / 255)

    // Recovery colours (audit B): green/orange/red + dark variants.
    static let recoveryGreen = Color(red: 0x4A / 255, green: 0xA7 / 255, blue: 0x3B / 255)
    static let recoveryDarkGreen = Color(red: 0x27 / 255, green: 0x73 / 255, blue: 0x38 / 255)
    static let recoveryOrange = Color(red: 0xE5 / 255, green: 0x91 / 255, blue: 0x19 / 255)
    static let recoveryDarkOrange = Color(red: 0xDF / 255, green: 0x71 / 255, blue: 0x0C / 255)
    static let recoveryRed = Color(red: 0xE0 / 255, green: 0x57 / 255, blue: 0x4F / 255)
    static let recoveryDarkRed = Color(red: 0xDA / 255, green: 0x36 / 255, blue: 0x2D / 255)

    // Calendar colours (WorkoutTab catalog, audit B).
    static let calendarInternal = dynamic(
        light: (0x61, 0xA2, 0xF8), dark: (0x77, 0xB2, 0xFF))
    static let calendarInternalLight = Color(red: 0xA4 / 255, green: 0xC8 / 255, blue: 0xF8 / 255)
    static let calendarExternal = dynamic(
        light: (0xBE, 0x89, 0xD7), dark: (0xCE, 0x98, 0xE7))
    static let calendarExternalLight = Color(red: 0xEE / 255, green: 0xC7 / 255, blue: 0xFF / 255)
    static let calendarMissed = Color(red: 0xFF / 255, green: 0x59 / 255, blue: 0x59 / 255)

    static let danger = recoveryRed
    static let warning = recoveryOrange
    static let success = recoveryGreen

    static let textPrimary = dynamic(
        light: (0x00, 0x00, 0x00), dark: (0xFF, 0xFF, 0xFF))
    static let textSecondary = dynamic(
        light: (0x3C, 0x3C, 0x43), dark: (0xEB, 0xEB, 0xF5)).opacity(0.60)
    static let textTertiary = dynamic(
        light: (0x3C, 0x3C, 0x43), dark: (0xEB, 0xEB, 0xF5)).opacity(0.30)

    /// Light/dark dynamic colour from 0-255 components.
    static func dynamic(light: (Int, Int, Int), dark: (Int, Int, Int)) -> Color {
        #if canImport(UIKit)
        return Color(uiColor: UIColor { traits in
            let c = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat(c.0) / 255, green: CGFloat(c.1) / 255,
                blue: CGFloat(c.2) / 255, alpha: 1)
        })
        #else
        return Color(
            red: Double(dark.0) / 255, green: Double(dark.1) / 255,
            blue: Double(dark.2) / 255)
        #endif
    }

    static func recoveryColor(_ fraction: Double) -> Color {
        switch fraction {
        case 0.9...: return recoveryGreen
        case 0.75..<0.9: return recoveryDarkGreen
        case 0.45..<0.75: return recoveryOrange
        case 0.25..<0.45: return recoveryDarkOrange
        default: return recoveryRed
        }
    }

    static func recoveryAmbientColor(_ fraction: Double) -> Color {
        switch fraction {
        case 0.75...:
            return dynamic(light: (0xE5, 0xF3, 0xE6), dark: (0x14, 0x29, 0x17))
        case 0.45..<0.75:
            return dynamic(light: (0xFB, 0xEF, 0xDD), dark: (0x2E, 0x21, 0x0F))
        default:
            return dynamic(light: (0xFA, 0xE3, 0xE1), dark: (0x38, 0x14, 0x12))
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
            Circle().stroke(GymmiTheme.textPrimary.opacity(0.12), lineWidth: lineWidth)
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
        fallbackLayout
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
