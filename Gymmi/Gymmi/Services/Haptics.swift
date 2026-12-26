import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// Haptic feedback, gated by the user's haptics setting
/// (original: enableTriggerHaptics).
@MainActor
enum GymmiHaptics {
    static var enabled = true

    static func success() {
        guard enabled else { return }
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        #endif
    }

    static func impact() {
        guard enabled else { return }
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif
    }

    static func selection() {
        guard enabled else { return }
        #if canImport(UIKit)
        UISelectionFeedbackGenerator().selectionChanged()
        #endif
    }
}
