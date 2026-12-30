//
//  PushSchedule.swift
//  Atlas
//

import Foundation

/// Which changes of a push can go out at the same time. Up to
/// `concurrentChanges` are sent at once; each change waits for the earlier
/// ones it depends on:
/// - A plain text edit (a `PATCH` with nothing to fill in, on the Store
///   Page, App Information or an In-App Event) depends on nothing but
///   earlier changes to the same resource, so two writes never race on one.
/// - An event's card or details page waits only for earlier art of the same
///   language; art for a language the push creates also waits for the app's
///   ordered changes (that language among them).
/// - A custom product page's own screenshots wait for the app's ordered
///   changes (the page and its texts among them) and for earlier ones of
///   the same page and language; its other languages go side by side.
/// - A new App Store version waits only for earlier new versions; the
///   texts written for it (`PendingChange.dependsOn`) wait only for it and
///   for earlier writes to the same resource (one language's localization,
///   its App Review details), so its languages go side by side.
/// - Tags of one app go one after another: each looks at what's still shown
///   before it hides one (`AppTagWrite`).
/// - Many similar creates (`PushSideBySideKey`: a price per territory, a
///   new language, a new subscription) go side by side with each other:
///   each waits for the app's earlier ordered changes and for an earlier
///   one with its key, and the ordered changes after them wait for them.
/// - A file for the reviewer waits for what makes or changes the App Review
///   details it's kept with, and for files removed, wherever they are in
///   the queue; nothing waits for it but the next file.
/// - Everything else (new languages, subscriptions, retention,
///   prices, In-App Texts, merged age rating answers…) keeps the queue's
///   order within its app, as when changes went one at a time.
enum PushSchedule {
    /// Changes in flight at once: Apple counts requests per hour, not at
    /// once (the hourly budget still paces the push), and uploads side by
    /// side cut a long push to a fraction.
    static let concurrentChanges = 8

    /// Requests one change fans out to at once (a subscription's price in
    /// every territory, `PushSlots.forEach`), shared by every change of the
    /// push that fans out the same way.
    static let concurrentRequests = concurrentChanges

    /// Uploads Apple may be processing at once beside them: a change Apple
    /// processes gives its place to the next and only checks back.
    static let processingAtOnce = 12

    /// Whether another change can start, with `running` changes going and
    /// `waitingOnApple` of them only waiting for Apple's processing.
    static func hasRoom(running: Int, waitingOnApple: Int) -> Bool {
        running - waitingOnApple < concurrentChanges && running < concurrentChanges + processingAtOnce
    }

    /// How long a processing upload waits between checks: 2 s alone, longer
    /// the more are processing, so the checks stay within Apple's hourly
    /// budget (about one every 2 s in all).
    static func pollInterval(waitingOnApple: Int) -> Duration {
        .seconds(max(2, 2 * waitingOnApple))
    }

    /// For each change, the indices of the earlier ones it waits for.
    static func waits(for changes: [PendingChange]) -> [[Int]] {
        let kinds = changes.map(Kind.init)
        let keys = changes.map(resourceKeys)
        return changes.indices.map { index in
            if kinds[index] == .reviewerFile { return reviewerFileWaits(index, in: changes) }
            return changes.indices.prefix(index).filter { earlier in
                if !keys[index].isDisjoint(with: keys[earlier]) { return true }
                if let version = changes[index].dependsOn { return changes[earlier].id == version }
                guard kinds[index] != .newVersion, changes[earlier].appID == changes[index].appID else { return false }
                switch kinds[index] {
                case .ordered, .artForANewLanguage, .pageScreenshots: return kinds[earlier] == .ordered || kinds[earlier] == .sideBySide
                case .sideBySide: return kinds[earlier] == .ordered
                case .independent, .art, .newVersion, .reviewerFile: return false
                }
            }
        }
    }

    /// The changes a file for the reviewer goes after, earlier or later in
    /// the queue.
    private static func reviewerFileWaits(_ index: Int, in changes: [PendingChange]) -> [Int] {
        let file = changes[index]
        return changes.indices.filter { other in
            let change = changes[other]
            guard other != index, change.appID == file.appID else { return false }
            if change.id == file.dependsOn { return true }
            return change.pushRequests.contains { request in
                if request.path == ReviewerFilePush.collectionPath { return other < index }
                return request.path.hasPrefix("/v1/appStoreReviewDetails") || request.path.hasPrefix(ReviewerFilePush.collectionPath)
            }
        }
    }

    private enum Kind: Equatable {
        case independent
        case art
        case artForANewLanguage
        case pageScreenshots
        /// "Create version 1.2": `POST /v1/appStoreVersions`.
        case newVersion
        /// An upload for App Review (`ReviewerFilePush`).
        case reviewerFile
        /// One of many similar creates (`PushSideBySideKey`).
        case sideBySide
        case ordered

        init(_ change: PendingChange) {
            let requests = change.pushRequests
            if change.id.hasPrefix(NewAppVersionChangeBuilder.idPrefix) {
                self = .newVersion
            } else if let first = requests.first, ReviewerFilePush(first) != nil {
                self = .reviewerFile
            } else if let first = requests.first, ProductPageScreenshotsPush(first) != nil {
                self = .pageScreenshots
            } else if let first = requests.first, InAppEventArtworkPush(first) != nil {
                self = InAppEventPushOrder.waitsForANewLanguage(change) ? .artForANewLanguage : .art
            } else if PushSideBySideKey.of(change) != nil {
                self = .sideBySide
            } else if change.mergeKey == nil, PushSchedule.independentSections.contains(change.section), !requests.isEmpty,
                      requests.allSatisfy({ $0.method == .patch && !PushSchedule.hasPlaceholder($0) })
            {
                self = .independent
            } else {
                self = .ordered
            }
        }
    }

    /// Sections whose plain `PATCH`es touch nothing shared: no draft
    /// version made on refusal, no group or page found once per push.
    private static let independentSections: Set<AppWorkspaceSection> = [.storePage, .appInformation, .inAppEvents]

    /// The resources a change writes: what a side-by-side create makes, its
    /// requests' paths, or an event image's language.
    private static func resourceKeys(_ change: PendingChange) -> Set<String> {
        if let key = PushSideBySideKey.of(change) { return [key] }
        if AppTagWrite(change) != nil { return ["appTags:\(change.appID)"] }
        return Set(change.pushRequests.map { request in
            InAppEventArtworkPush(request).map { "eventArtwork:\($0.localizationID)" }
                ?? ProductPageScreenshotsPush(request)?.resourceKey
                ?? AppPreviewSetPush(request)?.resourceKey
                ?? request.path
        })
    }

    /// A `{…}` Atlas fills in while pushing (`{createdID}`, `{secret:…}`,
    /// `{eventLocalization:…}`…): a path segment or a whole JSON string.
    static func hasPlaceholder(_ request: PushRequest) -> Bool {
        guard !request.path.contains("{") else { return true }
        guard let body = request.body else { return false }
        return String(bytes: body, encoding: .utf8)?.contains("\"{") == true
    }
}
