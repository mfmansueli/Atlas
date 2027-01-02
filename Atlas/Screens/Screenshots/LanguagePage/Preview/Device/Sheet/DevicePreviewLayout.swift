//
//  DevicePreviewLayout.swift
//  Atlas
//

import AppKit

/// How big Preview's sheet is over its window for an app without an iPhone
/// version: smaller, with smaller screenshots, where the window is narrow
/// or short, and never taller than it.
struct DevicePreviewLayout: Equatable {
    let isSmall: Bool
    let width: CGFloat
    /// The most the part between the title and the footer takes before it
    /// scrolls.
    let bodyMaxHeight: CGFloat

    /// `window` is the content size of the window under the sheet; nil
    /// before it's known, when the smallest window is assumed.
    init(platform: DevicePagePlatform, window: CGSize?) {
        let width = window?.width ?? Metrics.minimumWindowWidth
        // The sheet may cover the toolbar, so the window's whole height counts.
        let height = window.map { $0.height + Metrics.windowToolbarHeight } ?? Metrics.minimumWindowHeight
        isSmall = width < Metrics.devicePreviewWideWindow || height < Metrics.devicePreviewTallWindow
        let full = platform == .watch ? Metrics.watchPreviewSheetWidth : Metrics.landscapePreviewSheetWidth
        self.width = isSmall ? Metrics.devicePreviewSmallSheetWidth : full
        bodyMaxHeight = max(
            Metrics.watchPageOuterSize.height, height - Metrics.screenshotsPreviewSheetWindowMargin - Metrics.devicePreviewFrameHeight
        )
    }

    /// The window the sheet opens over, before `SheetParentSizeReader`
    /// says it.
    @MainActor static var currentWindow: CGSize? {
        let key = NSApp.keyWindow
        let window = key?.sheetParent ?? key ?? NSApp.mainWindow
            ?? NSApp.windows.first { $0.isVisible && $0.sheetParent == nil && $0.styleMask.contains(.titled) }
        return window?.contentLayoutRect.size
    }
}
