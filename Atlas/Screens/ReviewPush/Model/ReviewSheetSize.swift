//
//  ReviewSheetSize.swift
//  Atlas
//

import CoreGraphics

/// How big Review & Push is over a window: its own size in a tall one, and
/// in a lower one only as tall as the window leaves, so the title and the
/// buttons always show and the list between them scrolls.
struct ReviewSheetSize: Equatable {
    /// Screenshots, header and search images, or App Previews in the sheet.
    let showsImages: Bool
    /// The window under it; nil until it's known, taken as the smallest.
    let windowHeight: CGFloat?

    var width: CGFloat { showsImages ? Metrics.reviewSheetImagesWidth : Metrics.reviewSheetWidth }

    var height: CGFloat {
        let room = (windowHeight ?? Metrics.minimumWindowHeight) - Metrics.reviewSheetWindowMargin
        return min(showsImages ? Metrics.reviewSheetImagesHeight : Metrics.reviewSheetHeight, room)
    }

    /// Restore Previous Screenshots…, which opens over it from the same top.
    var restoreHeight: CGFloat { min(Metrics.reviewRestoreSheetHeight, height) }
}
