//
//  ExtrasReviewPlanner.swift
//  Atlas
//

import Foundation

/// Turns an app's saved extras into what Review & Push lists: every
/// header, search image and App Preview not on App Store Connect yet and
/// not discarded, with its checks and the localization it goes on.
struct ExtrasReviewPlanner {
    /// Where a made file is, by checksum and extension.
    var fileURL: (_ fileID: String, _ pathExtension: String) -> URL

    /// `live`: what each language shows now, when it was read, so a row
    /// says "added" or "replaced"; without it, a file Atlas pushed before
    /// counts as live.
    func plan(
        appID: StoreApp.ID, appName: String, extras: ScreenshotExtras?, context: ScreenshotsContext, live: LiveStoreArtworkSet? = nil
    ) -> ExtrasReviewPlan? {
        guard let extras, extras.hasArtwork || extras.hasPreviews || !extras.openTestProposals.isEmpty || extras.artworkRemovals?.isEmpty == false
        else { return nil }
        let pushed = extras.pushedChecksums ?? [:]
        let discarded = extras.discardedChecksums ?? [:]
        let localizations = Dictionary(context.localizations.map { ($0.key.code, $0.value) }, uniquingKeysWith: { first, _ in first })
        var items: [ExtrasReviewItem] = []
        var pushedCount = 0
        var discardedCount = 0
        for file in extras.artwork.sorted(by: Self.artworkOrder(primary: context.primaryLocale.code)) {
            guard pushed[file.id] != file.fileID else {
                pushedCount += 1
                continue
            }
            guard discarded[file.id] != file.fileID else {
                discardedCount += 1
                continue
            }
            items.append(ExtrasReviewItem(
                id: file.id, appID: appID, content: .artwork(file.kind), locale: file.locale, localeName: Self.name(of: file.locale),
                fileID: file.fileID, fileURL: fileURL(file.fileID, "png"), fileName: file.fileName, pixelSize: file.pixelSize, headline: file.headline,
                checks: file.checks ?? [], localizationID: localizations[file.locale],
                loopFileURL: file.loop.map { fileURL($0.fileID, ExtrasArtworkLoop.pathExtension) },
                livePlaces: Set(StoreArtworkPlace.allCases.filter { place in
                    place.shows(file.kind) && (live.map { $0.image(place, locale: file.locale) != nil } ?? (pushed[file.id] != nil))
                })
            ))
        }
        items += removals(extras, appID: appID, localizations: localizations, primary: context.primaryLocale.code)
        let versionBlock = Self.blockedReason(context)
        for preview in extras.previews.sorted(by: Self.previewOrder(primary: context.primaryLocale.code)) {
            guard pushed[preview.id] != preview.fileID else {
                pushedCount += 1
                continue
            }
            guard discarded[preview.id] != preview.fileID else {
                discardedCount += 1
                continue
            }
            items.append(ExtrasReviewItem(
                id: preview.id, appID: appID, content: .appPreview(preview.displayType, posterTimeCode: preview.posterTimeCode),
                locale: preview.locale, localeName: Self.name(of: preview.locale), fileID: preview.fileID,
                fileURL: fileURL(preview.fileID, "mov"), fileName: preview.fileName, pixelSize: preview.pixelSize, problems: preview.problems,
                versionBlock: versionBlock, localizationID: localizations[preview.locale], preview: preview
            ))
        }
        return ExtrasReviewPlan(
            appID: appID, appName: appName, directionName: extras.directionName, items: items, pushedCount: pushedCount,
            artwork: extras.artwork, primaryLocale: context.primaryLocale.code, variant: extras.variant, discardedCount: discardedCount,
            musicTitle: extras.hasPreviews ? extras.previewMusic?.title : nil,
            blockedReason: items.lazy.compactMap(\.versionBlock).first, testProposals: extras.openTestProposals
        )
    }

    /// Each live image marked to be deleted, by language: nothing goes up,
    /// so there's no file (the tile shows an empty box).
    private func removals(
        _ extras: ScreenshotExtras, appID: StoreApp.ID, localizations: [String: String], primary: String
    ) -> [ExtrasReviewItem] {
        (extras.artworkRemovals ?? [])
            .sorted { lhs, rhs in
                lhs.locale == rhs.locale ? lhs.place.rawValue < rhs.place.rawValue : Self.localeOrder(lhs.locale, rhs.locale, primary: primary)
            }
            .map { removal in
                ExtrasReviewItem(
                    id: removal.id, appID: appID, content: .artworkRemoval(removal.place), locale: removal.locale,
                    localeName: Self.name(of: removal.locale), fileID: removal.id, fileURL: fileURL(removal.id, "png"),
                    fileName: "", pixelSize: removal.place.kind.pixelSize, localizationID: localizations[removal.locale]
                )
            }
    }

    /// Why App Previews can't go: they're pushed on their own, so they need
    /// a version App Store Connect has and that takes images now.
    private static func blockedReason(_ context: ScreenshotsContext) -> String? {
        if let reason = context.versionBlock { return reason }
        guard context.startsNextVersion else { return nil }
        let version = context.suggestedNextVersion.versionString
        return String(
            localized: "They go in version \(version), which App Store Connect doesn’t have yet. Push something for it first.",
            comment: "kind:error · Review & Push, why Autopilot's App Previews can't be pushed yet"
        )
    }

    static func name(of code: String) -> String {
        StoreLocaleCatalog.locale(code: code)?.name ?? code
    }

    /// Primary language first, then by name; header, search, 16:9 in each.
    private static func artworkOrder(primary: String) -> (ExtrasArtworkFile, ExtrasArtworkFile) -> Bool {
        { lhs, rhs in
            if lhs.locale != rhs.locale { return localeOrder(lhs.locale, rhs.locale, primary: primary) }
            return kindIndex(lhs.kind) < kindIndex(rhs.kind)
        }
    }

    private static func previewOrder(primary: String) -> (ExtrasPreviewFile, ExtrasPreviewFile) -> Bool {
        { lhs, rhs in
            if lhs.locale != rhs.locale { return localeOrder(lhs.locale, rhs.locale, primary: primary) }
            return lhs.displayType.mcpValue < rhs.displayType.mcpValue
        }
    }

    private static func localeOrder(_ lhs: String, _ rhs: String, primary: String) -> Bool {
        if lhs == primary { return true }
        if rhs == primary { return false }
        return name(of: lhs).localizedStandardCompare(name(of: rhs)) == .orderedAscending
    }

    private static func kindIndex(_ kind: AutopilotArtworkKind) -> Int {
        AutopilotArtworkKind.storeArtwork.firstIndex(of: kind) ?? 0
    }
}
