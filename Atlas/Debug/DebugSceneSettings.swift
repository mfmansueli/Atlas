//
//  DebugSceneSettings.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// DEBUG-only: shows a scene as the Mac's Accessibility settings would,
/// without changing them.
///
/// - `-AtlasDebugAppearance light-contrast` (or `dark-contrast`): Increase
///   Contrast. `DebugSnapshot` sets light or dark for the same option; the
///   contrast itself comes only from the environment.
/// - `-AtlasDebugReduceMotion YES`: Reduce Motion.
/// - `-AtlasDebugQuiet YES`: no animations, which stop halfway in a window
///   nobody sees.
struct DebugSceneSettings: ViewModifier {
    private let increasesContrast: Bool
    private let reducesMotion: Bool

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        increasesContrast = Self.value(after: "-AtlasDebugAppearance", in: arguments)?.hasSuffix("-contrast") == true
        reducesMotion = Self.value(after: "-AtlasDebugReduceMotion", in: arguments) == "YES"
    }

    func body(content: Content) -> some View {
        content
            .transformEnvironment(\._colorSchemeContrast) { if increasesContrast { $0 = .increased } }
            .transformEnvironment(\._accessibilityReduceMotion) { if reducesMotion { $0 = true } }
            .transaction { transaction in
                guard DebugQuietWindows.isRequested else { return }
                transaction.animation = nil
                transaction.disablesAnimations = true
            }
    }

    private static func value(after flag: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }
}
#endif
