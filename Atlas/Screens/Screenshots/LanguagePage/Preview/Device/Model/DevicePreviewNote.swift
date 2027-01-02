//
//  DevicePreviewNote.swift
//  Atlas
//

import Foundation

/// The line under or beside the page: what a push changes, whose
/// screenshots these are, or how many there are.
struct DevicePreviewNote: Hashable, Sendable {
    let text: String?

    init(
        preview: DevicePreview, side: DevicePreviewSide, platform: DevicePagePlatform, locale: StoreLocale, primary: StoreLocale, isOnAppStore: Bool
    ) {
        let page = preview.page(side)
        if preview.hasChanges, side == .after {
            text = preview.changes.afterNote
        } else if page.shots.isEmpty {
            text = platform == .watch ? nil : Self.missing(on: platform)
        } else if page.isBorrowed {
            text = String(localized: "\(locale.name) uses the \(primary.name) screenshots.", comment: "kind:banner")
        } else if platform == .watch {
            text = Self.count(page.shots.count)
        } else {
            text = preview.hasChanges ? preview.changes.nowNote(isOnAppStore: isOnAppStore) : nil
        }
    }

    /// Apple takes one size of Apple Watch screenshots in every language.
    static func count(_ count: Int) -> String {
        String(localized: "\(count) screenshots, the same size in every language.", comment: "kind:caption · Preview on Apple Watch")
    }

    /// "This app needs at least one Apple Watch screenshot before you can
    /// submit it."
    static func missing(on platform: DevicePagePlatform) -> String {
        String(
            localized: "This app needs at least one \(platform.display.title) screenshot before you can submit it.",
            comment: "kind:empty-state · Preview, e.g. Apple Watch"
        )
    }
}
