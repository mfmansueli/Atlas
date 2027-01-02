//
//  DeviceCaptureDraft.swift
//  Atlas
//

import Foundation

/// The screenshots Atlas made from the captures just imported (board 117,
/// ic-vdone), before they're used: each capture with its place and its
/// caption, which can still change. Nothing is stored until Use.
struct DeviceCaptureDraft: Hashable, Sendable {
    struct Item: Hashable, Sendable, Identifiable {
        let file: ScreenshotHandChosenFile
        let placement: DeviceCapturePlacement
        /// The caption the set already had for its place.
        let original: ScreenshotCaption?
        /// What's written now; empty for none.
        var headline: String

        var id: UUID { file.id }
        var hasCaption: Bool { !headline.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        var isEdited: Bool { headline != (original?.headline ?? "") }
    }

    let device: DeviceSpec.Device
    let locale: StoreLocale
    /// The language is the store page's first one: its captions are written,
    /// not edited translations.
    let isPrimary: Bool
    private(set) var items: [Item]

    /// The captions written or changed here: what Discard would lose.
    var editedCount: Int { items.count(where: \.isEdited) }

    mutating func setHeadline(_ headline: String, for id: Item.ID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].headline = headline.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The caption to draw and keep: the set's own while it wasn't changed.
    func caption(for item: Item) -> ScreenshotCaption? {
        guard item.hasCaption else { return nil }
        if let original = item.original, !item.isEdited { return original }
        return ScreenshotCaption(
            headline: item.headline, subhead: item.original?.subhead, kicker: item.original?.kicker, provenance: isPrimary ? .written : .edited
        )
    }

    /// Atlas made n screenshots.
    var title: String {
        items.count == 1
            ? String(localized: "Atlas made 1 screenshot", comment: "kind:card-title · Captures, after an import")
            : String(localized: "Atlas made \(items.count) screenshots", comment: "kind:card-title · Captures, after an import")
    }

    var message: String {
        String(
            localized: "From your captures, with the template in use. Captions are in \(locale.name).",
            comment: "kind:description · Captures, after an import"
        )
    }

    var useTitle: String {
        items.count == 1
            ? String(localized: "Use 1 Screenshot", comment: "kind:button · Captures, after an import")
            : String(localized: "Use \(items.count) Screenshots", comment: "kind:button · Captures, after an import")
    }
}
