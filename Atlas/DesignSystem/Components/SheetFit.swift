//
//  SheetFit.swift
//  Atlas
//

import AppKit

/// A sheet's size in the app's window: the one it prefers, less in a
/// smaller window, so its footer never leaves the window.
@MainActor
enum SheetFit {
    /// The app's window, not one of its sheets; with Atlas in the
    /// background (no main or key window), the visible document window.
    static var window: CGSize? {
        let window = NSApp.mainWindow ?? NSApp.keyWindow
            ?? NSApp.windows.first { $0.isVisible && $0.sheetParent == nil && $0.styleMask.contains(.titled) }
        return window.map { root(of: $0).contentLayoutRect.size }
    }

    nonisolated static func size(_ preferred: CGSize, in window: CGSize?) -> CGSize {
        guard let window else { return preferred }
        let margin = Metrics.templateSheetMargin
        return CGSize(
            width: min(preferred.width, max(0, window.width - margin.width)),
            height: min(preferred.height, max(0, window.height - margin.height))
        )
    }

    private static func root(of window: NSWindow) -> NSWindow {
        window.sheetParent.map { root(of: $0) } ?? window
    }
}
