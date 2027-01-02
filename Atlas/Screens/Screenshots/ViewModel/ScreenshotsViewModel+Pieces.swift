//
//  ScreenshotsViewModel+Pieces.swift
//  Atlas
//

import Foundation

// What the page shows by the devices the app runs on (board 115): the tabs
// and the device menu, or the set's line; captions; and the views behind it.
// Everything asks `DeviceSpec.pieces`.
extension ScreenshotsViewModel {
    /// A device of the app has header and search artwork, so the page has
    /// the Screenshots · Header and Search tabs.
    var hasHeaderAndSearch: Bool {
        pageDevices.contains { $0.spec.pieces.hasHeaderAndSearch }
    }

    /// What the page shows: always the screenshots without a Header and
    /// Search tab.
    var pageKind: ScreenshotsKind {
        hasHeaderAndSearch ? viewState.kind : .screenshots
    }

    /// A device of the app has captions.
    var hasCaptionedDevice: Bool {
        pageDevices.contains { $0.spec.pieces.showsCaptions }
    }

    /// The views behind the page (Sets, Template, Captions and Captures):
    /// without captions there's no template to edit nor captions to write,
    /// and no sets either until Autopilot made one.
    var pageTabs: [ScreenshotsTab] {
        let tabs = ScreenshotsTab.allCases.filter { $0 != .preview }
        guard !hasCaptionedDevice else { return tabs }
        return tabs.filter { $0 == .captures || ($0 == .sets && matrix.hasTemplate) }
    }

    /// The app's own device doesn't use its captures as iPhone and iPad do:
    /// Import Captures… has its own page and sheets (`DeviceCapturesView`).
    var usesDeviceCaptures: Bool {
        context.family.mainDevice.spec.pieces.captures != .matched
    }

    /// That page is on screen: before the first capture, and while what
    /// Atlas made of new ones waits for Use. After that, Captures shows the
    /// coverage as on any device.
    var showsDeviceCaptures: Bool {
        guard usesDeviceCaptures, isLoaded, !showsLanguagePage else { return false }
        switch tab {
        case .captures: return !hasCaptures || deviceCaptures.draft != nil
        case .sets, .template: return !hasCaptures
        case .preview, .captions: return false
        }
    }

    /// The toolbar's line while that page shows; nil otherwise.
    var capturesStatus: String? {
        showsDeviceCaptures ? deviceCaptures.toolbarText : nil
    }

    /// The caption suggested for a screenshot: on a device with screens of
    /// its own (Apple Vision Pro), the one for the set slot its screen takes
    /// its caption from.
    func proposedCaption(for cell: ScreenshotCell) -> ProposedCaption? {
        guard let slot = document?.captionSlot(cell.key.slot, on: cell.key.displayType) else { return nil }
        return proposedCaption(locale: cell.key.locale, slot: slot)
    }
}
