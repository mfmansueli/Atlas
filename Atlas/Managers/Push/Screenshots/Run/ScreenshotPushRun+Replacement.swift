//
//  ScreenshotPushRun+Replacement.swift
//  Atlas
//

import Foundation

// When a set changed by hand can delete: once everything that takes its
// screenshots' place is in App Store Connect and Apple processed it. That's
// its own images or, for an Apple Watch set of an old size, the images of the
// new size in every language: the size is one for the app, so a language
// whose image failed keeps the old set up in all of them.
extension ScreenshotPushRun {
    /// Why the set can't delete its screenshots yet; nil when it can.
    func whyNotDeleted(_ groupID: String) async -> String? {
        guard let group = sets[groupID]?.group, let replacement = group.replacement else {
            return whyNotArrived(uploads(in: groupID), placing: groupID)
        }
        let coming = newSizeSets(of: group.appID).union([replacement.groupID])
        if let reason = whyNotArrived(coming.sorted().flatMap(uploads(in:)), placing: replacement.groupID) { return reason }
        guard uploads(in: replacement.groupID).isEmpty else { return nil }
        return await whyNotStanding(replacement.liveSet?.screenshots ?? [])
    }

    /// Looks again at the new size's images Apple was still processing, in
    /// every language at once: on a retry it may have finished since.
    func confirmNewSizes(before leaving: [String]) async {
        let coming = leaving.compactMap { sets[$0]?.group }.reduce(into: Set<String>()) { $0.formUnion(newSizeSets(of: $1.appID)) }
        await withTaskGroup(of: Void.self) { group in
            for id in coming { group.addTask { await self.confirmDelivery(id) } }
        }
    }

    /// The Apple Watch sets of `appID` the push adds to, in every language.
    private func newSizeSets(of appID: StoreApp.ID) -> Set<String> {
        Set(sets.filter { _, progress in
            progress.group.appID == appID && progress.group.displayType == .watch && progress.group.replacement == nil
        }.keys)
    }

    /// Why what the push sends isn't all there; nil when it is. `placing` is
    /// the set that takes the place of the one that waits.
    private func whyNotArrived(_ uploads: [Int], placing: String) -> String? {
        let missing = uploads.filter { !items[$0].isCommitted }
        if missing.contains(where: { items[$0].groupID == placing }) { return Self.notReplaced }
        if let elsewhere = missing.first { return Self.notReplaced(in: items[elsewhere].localeName) }
        return uploads.contains { !items[$0].isDeliveryConfirmed } ? Self.stillProcessing : nil
    }

    /// Nothing goes in the new size's set this time: what an earlier push put
    /// there has to be there, and processed.
    private func whyNotStanding(_ screenshots: [LiveScreenshot]) async -> String? {
        guard !screenshots.isEmpty else { return Self.notReplaced }
        for screenshot in screenshots {
            guard let known = screenshot.deliveryState, !known.isComplete else { continue }
            guard let response = try? await fetch(ScreenshotUploadRequests.statusPath(screenshotID: screenshot.id)),
                  let delivery = ScreenshotUploadRequests.deliveryState(in: response.data) else { return Self.stillProcessing }
            if delivery.isFailed { return Self.notReplaced }
            if !delivery.isComplete { return Self.stillProcessing }
        }
        return nil
    }

    private static var notReplaced: String { String(localized: "Not deleted: an image in this set didn’t go.") }

    private static func notReplaced(in language: String) -> String {
        String(
            localized: "Not deleted: an image in \(language) didn’t go.",
            comment: "kind:error · the old Apple Watch set stays until the new size is in every language"
        )
    }

    private static var stillProcessing: String {
        String(localized: "Not deleted yet: Apple is still processing the new images. Push again in a few minutes.")
    }

    /// The languages of `appID` whose restored Apple Watch screenshots are
    /// back while the other size's haven't left: what was chosen and didn't go.
    func restoresWaiting(appID: StoreApp.ID) -> Set<String> {
        Set(items.filter { item in
            item.appID == appID && item.plan.isRestore && item.plan.content == .delete && item.status != .done
        }.map(\.plan.cell.locale))
    }
}
