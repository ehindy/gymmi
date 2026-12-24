import SwiftUI

/// Adaptive two-pane container engineered for **iPhone Duo** (closed 5.4" outer display,
/// open 7.6" inner display, half-folded book pose, and Split View multitasking).
///
/// - On **iOS 27.1+**, delegates directly to SwiftUI's `ArrangementView` so the system
///   automatically stacks panes when closed, places them side-by-side when open, and keeps
///   content clear of the fold/reserved regions.
/// - On **iOS 17–27.0**, adapts via `horizontalSizeClass` and `verticalSizeClass`.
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
                primary
                    .frame(maxWidth: .infinity, alignment: .top)
                secondary
                    .frame(maxWidth: .infinity, alignment: .top)
            }
        } else {
            VStack(spacing: spacing) {
                primary
                secondary
            }
        }
    }
}

/// Adaptive grid columns for History and Recovery screens across closed and open Duo widths.
enum GymmiAdaptiveGrid {
    static func columns(for horizontalSizeClass: UserInterfaceSizeClass?) -> [GridItem] {
        if horizontalSizeClass == .regular {
            return [GridItem(.adaptive(minimum: 280, maximum: 520), spacing: 14, alignment: .top)]
        }
        return [GridItem(.flexible(), spacing: 12)]
    }
}
