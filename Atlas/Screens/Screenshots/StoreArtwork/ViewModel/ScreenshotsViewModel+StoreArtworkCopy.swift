//
//  ScreenshotsViewModel+StoreArtworkCopy.swift
//  Atlas
//

import CoreGraphics
import Foundation

/// Header and Search (board 94): "In every language", Open, and Copy to
/// Other Languages… / Copy from English (U.S.)…. A copy is written as
/// each language's own file, waits in Review & Push with Undo in the
/// toast, and flies there as "Artwork in 3 languages".
extension ScreenshotsViewModel {
    // MARK: - In every language

    /// Every language on the page, the open one marked (none in All
    /// Languages).
    var storeArtworkLanguageRows: [StoreArtworkLanguageRow] {
        StoreArtworkLanguageRow.rows(locales: pageLocales, open: pageShowsAll ? nil : currentPageLocale) { place, code in
            storeArtworkSlot(place, locale: code).state
        }
    }

    /// Whether `locale` shows artwork in `place` after the next push.
    func storeArtworkShows(_ place: StoreArtworkPlace, locale: String) -> Bool {
        storeArtworkSlot(place, locale: locale).state.showsOnStore
    }

    func storeArtworkShowsAny(locale: String) -> Bool {
        StoreArtworkPlace.allCases.contains { storeArtworkShows($0, locale: locale) }
    }

    /// Open on a row: that language at the top of the tab.
    func openStoreArtworkLanguage(_ locale: StoreLocale) {
        pageLocale = locale
        pageShowsAll = false
    }

    // MARK: - Copy

    /// Where Copy… takes the artwork from for the open language: the open
    /// language when it has some, else the primary language, else the
    /// first language with some; nil when no language has any.
    func storeArtworkCopySource(for open: StoreLocale) -> StoreLocale? {
        if storeArtworkShowsAny(locale: open.code) { return open }
        let primary = context.primaryLocale
        if primary.code != open.code, storeArtworkShowsAny(locale: primary.code) { return primary }
        return pageLocales.first { $0.code != open.code && storeArtworkShowsAny(locale: $0.code) }
    }

    /// "Copy to Other Languages…", or "Copy from English (U.S.)…" when the
    /// open language has none; nil when there's nothing to copy or no other
    /// language.
    func storeArtworkCopyTitle(for open: StoreLocale) -> String? {
        guard pageLocales.contains(where: { $0.code != open.code }), let source = storeArtworkCopySource(for: open) else { return nil }
        return source.code == open.code
            ? String(localized: "Copy to Other Languages…", comment: "kind:button · Header and Search")
            : String(localized: "Copy from \(source.name)…", comment: "kind:button · Header and Search")
    }

    /// Opens the sheet for the open language: from it to the others, or
    /// from the source into it alone.
    func openStoreArtworkCopy(for open: StoreLocale) {
        guard let source = storeArtworkCopySource(for: open) else { return }
        artworkCopy = StoreArtworkCopyDraft.make(
            source: source, locales: pageLocales, shows: { storeArtworkShows($0, locale: $1) }, checking: source.code == open.code ? nil : open.code
        )
    }

    /// Copy to N Languages: each checked language gets its own copy of each
    /// checked place's file.
    func copyStoreArtwork(_ draft: StoreArtworkCopyDraft, date: Date = .now) async {
        artworkCopy = nil
        var files: [StoreArtworkPlace: ExtrasArtworkFile] = [:]
        for place in draft.copiedPlaces {
            if let file = await storeArtworkSourceFile(place, locale: draft.source.code, date: date) { files[place] = file }
        }
        let plan = StoreArtworkCopyPlan(draft: draft, places: draft.copiedPlaces.filter { files[$0] != nil }) { [liveArtwork] place, code in
            liveArtwork.image(place, locale: code) != nil
        }
        guard !plan.isEmpty, var document else {
            notice = String(localized: "The artwork wasn’t copied. Try again, or add it to each language.", comment: "kind:error")
            return
        }
        let before = document
        var extras = document.extras ?? .byHand(at: date)
        let copied = draft.copiedPlaces.compactMap { files[$0] }
        for locale in plan.locales {
            extras.copyStoreArtwork(copied, to: locale, at: date)
        }
        document.extras = extras
        PushFlightCenter.shared.nameNextFlight(plan.flightLabel)
        await commitStoreArtwork(document, before: before, toast: plan.toast)
    }

    /// The file `place` shows in `locale`: the one waiting, the one Atlas
    /// pushed, or what's live downloaded at its full size into the Extras
    /// folder. Nil when there's none or it can't be read.
    func storeArtworkSourceFile(_ place: StoreArtworkPlace, locale: String, date: Date = .now) async -> ExtrasArtworkFile? {
        let slot = storeArtworkSlot(place, locale: locale)
        switch slot.state {
        case .new, .replaced:
            return slot.pending
        case .live:
            if let pushed = slot.pushed, FileManager.default.fileExists(atPath: storeArtworkFileURL(pushed).path) { return pushed }
            guard let live = slot.live else { return nil }
            return await downloadedStoreArtwork(live, place: place, locale: locale, date: date)
        case .willBeDeleted, .none:
            return nil
        }
    }

    /// What's live, as a PNG in the Extras folder. A moving one comes as its
    /// poster frame.
    private func downloadedStoreArtwork(_ live: LiveArtworkImage, place: StoreArtworkPlace, locale: String, date: Date) async -> ExtrasArtworkFile? {
        let width = live.pixelSize?.width ?? place.kind.pixelSize.width
        guard let image = await services.liveArtworkImage(live, pixelWidth: width), let data = ScreenshotPNG.data(image) else { return nil }
        let fileID = ScreenshotPNG.checksum(data)
        let url = services.extrasFileURL(fileID, pathExtension: "png", for: app)
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            if !FileManager.default.fileExists(atPath: url.path) { try data.write(to: url, options: .atomic) }
        } catch {
            return nil
        }
        return ExtrasArtworkFile(
            kind: place.kind, locale: locale, fileID: fileID, headline: "", fits: true, byteCount: data.count, checks: [],
            byHand: ExtrasArtworkHandFile(
                fileName: "\(place.rawValue)-\(locale).png", pixelSize: PixelSize(width: image.width, height: image.height), addedAt: date
            )
        )
    }
}
