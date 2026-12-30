//
//  DebugWindowReady.swift
//  Atlas
//

#if DEBUG
import AppKit

/// When a scene can open a popover: macOS closes one that's open as the app
/// comes to the front, which a UI test does right after the launch.
enum DebugWindowReady {
    /// Waits for the app to be in front, 3 seconds at most (a scene opened
    /// in the background never is), then for its page to settle.
    @MainActor
    static func wait() async {
        for _ in 0..<30 where !NSApp.isActive {
            try? await Task.sleep(for: .milliseconds(100))
        }
        try? await Task.sleep(for: .milliseconds(800))
    }
}
#endif
