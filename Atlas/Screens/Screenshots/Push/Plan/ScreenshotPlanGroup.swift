//
//  ScreenshotPlanGroup.swift
//  Atlas
//

import Foundation

/// One screenshot set a push changes: a locale × display type, with the
/// images that go into it in slot order. Review & Push shows one group
/// per set; the uploader works set by set.
struct ScreenshotPlanGroup: Identifiable, Hashable, Sendable {
    var appID: StoreApp.ID
    var locale: StoreLocale
    var displayType: ScreenshotDisplayType
    /// Which of Apple Watch's sets it is, by its screenshots' size; nil on
    /// other devices.
    var watchType: WatchScreenshotType?
    /// The version localization the set belongs to.
    var localizationID: String?
    /// The set live now, with its order; nil when the push creates it.
    var liveSet: LiveScreenshotSet?
    /// An empty set App Store Connect already has here: the push fills it
    /// instead of creating one, which would be refused.
    var emptySetID: String?
    var items: [ScreenshotPlanItem]
    /// Live screenshots Atlas put in a restored set since the kept ones left
    /// it, that no kept one replaces: the push deletes them.
    var extraLive: [LiveScreenshot] = []
    /// The order a restored set ends in: what stays, with each kept
    /// screenshot back in its place. Nil for other groups.
    var restoredOrder: [ScreenshotHandTarget]?
    /// When the group puts kept screenshots back: when they were kept,
    /// for "Restore from Oct 12".
    var restoredFrom: Date?
    /// The App Previews in this locale and display type. They're listed
    /// read-only; nothing here uploads or deletes them.
    var previews: LiveAppPreviewSet?
    /// A set changed by hand: what goes in each place, in order. The push
    /// leaves the set in this order; nil for the template's sets.
    var arrangement: [ScreenshotHandTarget]?
    /// The set is planned on the version on the App Store and goes in the
    /// next one, which the push creates: it's found there again before
    /// anything is sent (`ScreenshotSetMove`).
    var waitsForVersion = false
    /// The language is new too: the change that makes its page in that
    /// version, which the set waits for as well.
    var waitsForPage: PendingChange.ID?
    /// An Apple Watch set of a size the language's screenshots don't have any
    /// more: the set that takes its place, which goes first. This one only
    /// loses screenshots.
    var replacement: ScreenshotSetReplacement?
    /// The language has Apple Watch screenshots of another size now, so it
    /// doesn't show the primary language's even without `liveSet`.
    var hasOtherSize = false

    var id: String { Self.id(appID: appID, locale: locale, displayType: displayType, watchType: watchType) }

    /// A language has one set per device, and on Apple Watch one per size.
    static func id(appID: StoreApp.ID, locale: StoreLocale, displayType: ScreenshotDisplayType, watchType: WatchScreenshotType?) -> String {
        let device = "\(appID)|\(locale.code)|\(displayType.rawValue)"
        return watchType.map { "\(device)|\($0.rawValue)" } ?? device
    }

    /// The language has no screenshots of its own on the device: the App
    /// Store shows the primary language's until this push.
    var showsPrimary: Bool { liveSet == nil && !hasOtherSize }

    var isRestore: Bool { restoredFrom != nil }

    /// Live screenshots the push replaces or removes.
    var deleteCount: Int { items.count { $0.old != nil && $0.content != .reorder } + extraLive.count }

    var isHand: Bool { arrangement != nil }

    /// The push moves the set from its old type to the App Asset Library,
    /// where new screenshots for the device go. An old set that's only
    /// losing or reordering screenshots stays.
    var movesToLibrary: Bool {
        liveSet?.oldTypeScreenshots.isEmpty == false && items.contains { !$0.content.isSetChange }
    }

    /// The live screenshots that move with the new images: the push uploads
    /// each one again, then deletes the old copy.
    var movedCount: Int {
        guard movesToLibrary, let old = liveSet?.oldTypeScreenshots else { return 0 }
        let leaving = Set(items.filter { $0.content != .reorder }.compactMap(\.old?.id) + extraLive.map(\.id))
        return old.count { !leaving.contains($0.id) }
    }

    /// The assistant whose accepted proposals some of the images carry.
    var assistant: ChangeSource? {
        items.first { $0.source.isAssistant }?.source
    }

    /// "5 images", or for a set changed by hand "2 images, 1 delete".
    var countTitle: String {
        let uploads = items.count { !$0.content.isSetChange }
        let deletes = items.count { $0.content == .delete }
        var parts: [String] = []
        if uploads > 0 || deletes == 0 { parts.append(uploads == 1 ? String(localized: "1 image") : String(localized: "\(uploads) images")) }
        if deletes > 0 { parts.append(deletes == 1 ? String(localized: "1 delete") : String(localized: "\(deletes) deletes")) }
        if items.contains(where: { $0.content == .reorder }) { parts.append(String(localized: "new order")) }
        return parts.joined(separator: ", ")
    }
}
