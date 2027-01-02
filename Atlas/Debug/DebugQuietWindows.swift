//
//  DebugQuietWindows.swift
//  Atlas
//

#if DEBUG
import AppKit
import ObjectiveC

/// DEBUG-only: `-AtlasDebugQuiet` beside `-AtlasDebugSnapshot` draws a scene
/// without anyone seeing it. Atlas opened with `open -g` never comes to the
/// front; here its windows turn see-through as they're made, it leaves the
/// Dock, and it draws as the app in use, so filled buttons keep their colour.
@MainActor
enum DebugQuietWindows {
    static let isRequested = ProcessInfo.processInfo.arguments.contains("-AtlasDebugQuiet")

    static func startIfRequested() {
        guard isRequested else { return }
        Task { @MainActor in
            var isFirst = true
            while !Task.isCancelled {
                let windows = NSApplication.shared.windows
                for window in windows where window.alphaValue > 0 {
                    window.alphaValue = 0
                    window.ignoresMouseEvents = true
                }
                // Not before the first window: a Dock-less app gets none.
                if isFirst, windows.contains(where: { $0.styleMask.contains(.titled) }) {
                    isFirst = false
                    NSApplication.shared.setActivationPolicy(.accessory)
                    drawAsInUse()
                }
                try? await Task.sleep(for: .milliseconds(4))
            }
        }
    }

    /// The questions AppKit and SwiftUI ask before drawing in colour or grey.
    private static func drawAsInUse() {
        let yes: @convention(block) (AnyObject) -> Bool = { _ in true }
        let names = ["isKeyWindow", "isMainWindow", "hasKeyAppearance", "hasMainAppearance", "_hasActiveAppearance", "_hasKeyAppearance"]
        for name in names {
            guard let method = class_getInstanceMethod(NSWindow.self, Selector((name))) else { continue }
            method_setImplementation(method, imp_implementationWithBlock(yes))
        }
        if let method = class_getInstanceMethod(NSApplication.self, #selector(getter: NSApplication.isActive)) {
            method_setImplementation(method, imp_implementationWithBlock(yes))
        }
        for window in NSApplication.shared.windows {
            NotificationCenter.default.post(name: NSWindow.didBecomeKeyNotification, object: window)
        }
        NotificationCenter.default.post(name: NSApplication.didBecomeActiveNotification, object: NSApplication.shared)
    }
}
#endif
