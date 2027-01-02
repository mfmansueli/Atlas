//
//  ScreenshotRestoreDraft.swift
//  Atlas
//

import Foundation

/// What putting back the screenshots a push replaced does now, before
/// anything is queued: per language and device, what comes back and what
/// comes off (README-DS §33). It's planned like the push that would send it,
/// so the sheet promises what happens.
///
/// Apple Watch has one size for the app: when the kept one isn't the size
/// it uses now, every language goes back together. Otherwise each language
/// goes back on its own, with all its devices.
struct ScreenshotRestoreDraft: Hashable, Sendable {
    /// Every language the push sent images to, on each device it kept some
    /// for, the ones with kept screenshots first.
    var pages: [ScreenshotRestorePage]
    var isWatchTogether: Bool
    /// What each language's restore queues.
    var requests: [ScreenshotRestoreRequest]
    /// Changes made by hand in the same sets and not pushed yet.
    var edits: [ScreenshotPlanItem] = []
    /// The languages the template makes screenshots for, which stops when
    /// they're restored.
    var templateLocales: Set<String> = []
    /// "English (U.S.)", for a language that had none of its own.
    var primaryLocaleName: String
    /// What's live couldn't be read: what comes off isn't known.
    var liveProblem: String?

    /// Only what was kept, when what's live couldn't be read.
    static func keptOnly(_ backup: ScreenshotBackup, codes: [String], primaryLocaleName: String, problem: String) -> ScreenshotRestoreDraft {
        let locales = codes.compactMap(StoreLocaleCatalog.locale(code:))
        let pages = ScreenshotDisplayType.studio.flatMap { display in
            locales.compactMap { locale -> ScreenshotRestorePage? in
                let images = backup.images(locale: locale.code).filter { $0.displayType == display }
                guard !images.isEmpty else { return nil }
                return ScreenshotRestorePage(
                    locale: locale, displayType: display, hasKept: true, comesBack: images.sorted(by: ScreenshotBackupImage.isBefore), comesOff: []
                )
            }
        }
        return ScreenshotRestoreDraft(pages: pages, isWatchTogether: false, requests: [], primaryLocaleName: primaryLocaleName, liveProblem: problem)
    }

    /// The devices to look at, one at a time.
    var displays: [ScreenshotDisplayType] {
        ScreenshotDisplayType.studio.filter { display in pages.contains { $0.displayType == display && ($0.hasKept || !$0.comesOff.isEmpty) } }
    }

    func pages(on display: ScreenshotDisplayType) -> [ScreenshotRestorePage] {
        pages.filter { $0.displayType == display }
    }

    /// Whether every language goes back at once on `display`.
    func isTogether(on display: ScreenshotDisplayType) -> Bool { display == .watch && isWatchTogether }

    /// What Restore queues from `page`: every language's Apple Watch
    /// screenshots, or all of the language's others.
    func requests(from page: ScreenshotRestorePage) -> [ScreenshotRestoreRequest] {
        let together = isTogether(on: page.displayType)
        return requests.filter { together ? $0.onlyOn == .watch : $0.onlyOn == nil && $0.locale == page.locale.code }
    }

    /// What goes back with `codes`' screenshots: theirs, and Apple Watch's
    /// in every language when it goes back together.
    func requests(for codes: [String]) -> [ScreenshotRestoreRequest] {
        let bringsWatch = requests.contains { $0.onlyOn == .watch && codes.contains($0.locale) }
        return requests.filter { $0.onlyOn == .watch ? bringsWatch : codes.contains($0.locale) }
    }

    /// The pages `requests` put back.
    private func pages(of requests: [ScreenshotRestoreRequest]) -> [ScreenshotRestorePage] {
        pages.filter { page in requests.contains { $0.locale == page.locale.code && $0.covers(page.displayType) } }
    }

    /// How many screenshots `requests` bring back, in every language.
    func count(of requests: [ScreenshotRestoreRequest]) -> Int {
        pages(of: requests).reduce(0) { $0 + $1.comesBack.count }
    }

    /// The changes made by hand that `requests` drop.
    func lost(to requests: [ScreenshotRestoreRequest]) -> [ScreenshotPlanItem] {
        edits.filter { edit in requests.contains { $0.locale == edit.cell.locale && $0.covers(edit.cell.displayType) } }
    }
}
