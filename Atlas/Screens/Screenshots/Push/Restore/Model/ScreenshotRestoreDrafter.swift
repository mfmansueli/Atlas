//
//  ScreenshotRestoreDrafter.swift
//  Atlas
//

import Foundation

/// Works out a `ScreenshotRestoreDraft`: the requests a push's kept
/// screenshots would queue, and what the push that sends them would do. Pure.
struct ScreenshotRestoreDrafter {
    var backup: ScreenshotBackup
    /// Every language the push sent images to, in its order.
    var localeCodes: [String]
    var input: ScreenshotPlanInput
    /// What waits in Review & Push now.
    var plan: ScreenshotPushPlan?

    func draft() -> ScreenshotRestoreDraft {
        let isTogether = isWatchTogether
        let requests = localeCodes.flatMap { requests(for: $0, isWatchTogether: isTogether) }
        return ScreenshotRestoreDraft(
            pages: pages(of: requests), isWatchTogether: isTogether, requests: requests, edits: edits,
            templateLocales: Set(requests.filter { request in
                request.pinsLocale != false
                    && ScreenshotDisplayType.studio.contains { input.document.rendersByTemplate(locale: request.locale, displayType: $0) }
            }.map(\.locale)),
            primaryLocaleName: input.context.primaryLocale.name
        )
    }

    /// Whether the kept Apple Watch screenshots have another size than the
    /// app uses now, live or changed by hand.
    private var isWatchTogether: Bool {
        let kept = Set(backup.images.filter { $0.displayType == .watch }.compactMap(\.pixelSize))
        let live = input.live.screenshotSets.filter { $0.displayType == .watch }.flatMap(\.screenshots).compactMap(\.pixelSize)
        let files = (input.document.handSets ?? []).filter { $0.displayType == .watch }.flatMap(\.kept).compactMap { $0.file?.pixelSize }
        return !kept.isEmpty && !Set(live + files).isSubset(of: kept)
    }

    private func requests(for code: String, isWatchTogether: Bool) -> [ScreenshotRestoreRequest] {
        let images = backup.images(locale: code)
        let watch = images.filter { $0.displayType == .watch }
        guard isWatchTogether else { return [request(for: code, images: images)].compactMap(\.self) }
        var together = request(for: code, images: watch) ?? withNothingKept(code)
        together?.onlyOn = .watch
        together?.pinsLocale = input.document.rendersByTemplate(locale: code, displayType: .watch) ? nil : false
        return [request(for: code, images: images.filter { $0.displayType != .watch }), together].compactMap(\.self)
    }

    private func request(for code: String, images: [ScreenshotBackupImage]) -> ScreenshotRestoreRequest? {
        guard !images.isEmpty else { return nil }
        let types = Self.watchTypes(of: images)
        return ScreenshotRestoreRequest(
            locale: code, backupID: backup.id, backupDate: backup.date, images: images, watchTypes: types.isEmpty ? nil : types
        )
    }

    /// A language with no Apple Watch screenshots before the push: what Atlas
    /// put there at the other size comes off too, and it shows the primary
    /// language's again.
    private func withNothingKept(_ code: String) -> ScreenshotRestoreRequest? {
        let types = Self.watchTypes(of: backup.images)
        guard input.live.screenshotSets.contains(where: { set in
            guard set.locale == code, set.displayType == .watch, let type = set.watchSetType, !types.contains(type) else { return false }
            return set.screenshots.contains { input.document.isFromAtlas($0, locale: code, displayType: .watch) }
        }) else { return nil }
        return ScreenshotRestoreRequest(locale: code, backupID: backup.id, backupDate: backup.date, images: [], watchTypes: types)
    }

    private static func watchTypes(of images: [ScreenshotBackupImage]) -> [WatchScreenshotType] {
        WatchScreenshotType.allCases.filter { type in images.contains { $0.watchSetType == type } }
    }

    // MARK: - What it does

    private func pages(of requests: [ScreenshotRestoreRequest]) -> [ScreenshotRestorePage] {
        var input = input
        input.state = ScreenshotPushState(restores: requests)
        for request in requests where request.pinsLocale != false { input.document.scope.pin(request.locale, at: backup.date) }
        let groups = ScreenshotPushPlanner().restoring(input).groups.values
        let displays = ScreenshotDisplayType.studio.filter { display in
            requests.contains { $0.covers(display) }
        }
        let pages = displays.flatMap { display in
            localeCodes.compactMap { code -> ScreenshotRestorePage? in
                guard let locale = input.locales.first(where: { $0.code == code }) else { return nil }
                let sets = groups.filter { $0.locale.code == code && $0.displayType == display }
                return ScreenshotRestorePage(
                    locale: locale, displayType: display,
                    hasKept: backup.images(locale: code).contains { $0.displayType == display },
                    comesBack: sets.flatMap(\.items).compactMap(\.content.backupImage).sorted(by: ScreenshotBackupImage.isBefore),
                    comesOff: sets.flatMap { $0.items.compactMap(\.old) + $0.extraLive }
                )
            }
        }
        return pages.filter(\.hasKept) + pages.filter { !$0.hasKept }
    }

    /// The changes made by hand waiting in Review & Push.
    private var edits: [ScreenshotPlanItem] {
        guard let plan else { return [] }
        let byHand = Set(plan.groups.filter { $0.isHand && !$0.isRestore }.flatMap(\.items).map(\.id))
        return plan.countedItems.filter { byHand.contains($0.id) }
    }
}
