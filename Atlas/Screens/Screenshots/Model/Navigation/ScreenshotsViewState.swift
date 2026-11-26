//
//  ScreenshotsViewState.swift
//  Atlas
//

import Foundation

/// Where the person is on the Screenshots page (board 93A): the language
/// open in the strip (or All Languages), Screenshots or Header and Search,
/// the device in the device menu, whether the App Store preview sheet is
/// open, and the screenshot picked. `ScreenshotsViewModel.viewState` holds
/// it; `pageLocale`, `pageShowsAll`, `displayType` and `handSelection` read
/// and write it.
struct ScreenshotsViewState: Hashable, Sendable {
    /// The language open in the strip; nil is the primary one. Kept while
    /// All Languages shows, so going back opens it again.
    var locale: StoreLocale?
    /// The strip's All Languages card instead of one language.
    var showsAllLanguages = false
    var kind: ScreenshotsKind = .screenshots
    /// The device menu's choice; its display type is the set in view.
    var device: DeviceSpec.Device = .iPhone
    /// Preview's sheet, the App Store page as people see it.
    var isPreviewPresented = false
    /// The screenshot picked, to move, replace or delete.
    var selection: ScreenshotHandSelection?

    var displayType: ScreenshotDisplayType { device.displayType }
}
