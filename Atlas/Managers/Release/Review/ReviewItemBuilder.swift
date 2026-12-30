//
//  ReviewItemBuilder.swift
//  Atlas
//

import Foundation

/// The list of what's ready (or almost) from what was read: purchases,
/// their groups and messages, then pages, events, page tests and artwork.
/// What Apple already has isn't in it, and neither is a draft with nothing
/// new in it.
struct ReviewItemBuilder {
    var snapshot: ReviewSnapshot
    var events: [InAppEvent] = []
    /// What stops an event, or is worth knowing before it goes, by event:
    /// its page's own checks (`EventSubmitPreflight`).
    var eventProblems: [InAppEvent.ID: ReviewItem.Problem] = [:]
    var eventCautions: [InAppEvent.ID: String] = [:]
    /// Purchases whose new picture waits in Review & Push: Submit pushes it
    /// first, so the one Apple rejected is as good as replaced.
    var queuedPictures: Set<PromotedPurchaseOwner> = []

    func items() -> [ReviewItem] {
        let own = purchases + messages + pages + shownEvents + pageTests + artwork
        let sent = Set(snapshot.submissions.filter(\.takesPlace).flatMap(\.parts))
        let offered = own.filter { sent.isDisjoint(with: $0.parts) }
        return offered + outside(besides: Set(offered.flatMap(\.parts)))
    }

    /// The app was never approved: nothing goes without its first version.
    private var needsFirstVersion: Bool { snapshot.liveVersion == nil }

    private var firstVersionText: String {
        String(localized: "It has to go with your app’s first version.", comment: "kind:description · why something can’t go to App Review alone")
    }

    private static var rejectedText: String {
        String(localized: "Apple rejected it last time. Check it’s fixed.", comment: "kind:description · Submit sheet, before sending it again")
    }

    /// The API gives no reason, so it can go again as it is: it may have
    /// been the texts, or the picture was replaced in App Store Connect.
    private static var rejectedPictureText: String {
        String(
            localized: "Apple rejected it last time. Check its picture and texts.",
            comment: "kind:description · Submit sheet, a purchase with a new picture, before sending it again"
        )
    }

    // MARK: - Purchases

    private var purchases: [ReviewItem] { snapshot.purchases.compactMap(item) }

    private func item(_ purchase: ReviewPurchase) -> ReviewItem? {
        guard purchase.isOutOfReview, let next = purchase.history.next, let change = change(in: purchase) else { return nil }
        var item = ReviewItem(
            kind: purchase.kind, ownerID: purchase.id, parts: Self.parts(of: purchase, version: next), name: purchase.name, change: change,
            facts: facts(of: purchase, change: change), revision: Self.revision(of: purchase, version: next)
        )
        if change == .new { item.problem = problem(of: purchase) }
        let isReplacing = purchase.owner.map(queuedPictures.contains) == true
        if !isReplacing, purchase.history.nextStage(replacedPictureIDs: snapshot.replacedPictureIDs) == .rejected {
            item.caution = purchase.history.newPicture == nil ? Self.rejectedText : Self.rejectedPictureText
        }
        if let type = purchase.type, !snapshot.approvedTypes.contains(type) {
            item.needsVersion = true
            item.needsVersionReason = type.firstText
        } else if needsFirstVersion {
            item.needsVersion = true
            item.needsVersionReason = firstVersionText
        }
        return item
    }

    private static let missingMetadata = "MISSING_METADATA"

    /// Its own version, after its group's when Apple never saw the group.
    private static func parts(of purchase: ReviewPurchase, version: PurchaseVersion) -> [ReviewItemPart] {
        var parts = [ReviewItemPart(kind: purchase.kind, resourceID: version.id)]
        if let group = purchase.group, !group.isApproved, let next = group.history.next, next.stage != .inReview {
            parts.insert(ReviewItemPart(kind: .subscriptionGroup, resourceID: next.id), at: 0)
        }
        return parts
    }

    /// What's new since the App Store's version; nil when nothing is, or
    /// when it isn't a row of its own.
    private func change(in purchase: ReviewPurchase) -> ReviewItem.Change? {
        let history = purchase.history
        guard purchase.wasApproved else {
            // A new group goes with its first subscription. Barely started,
            // a purchase has nothing to name on the App Store yet.
            let isStarted = purchase.state != Self.missingMetadata || history.hasNewTexts || history.newPicture != nil
            return purchase.kind != .subscriptionGroup && isStarted ? .new : nil
        }
        return switch (history.hasNewTexts, history.newPicture != nil) {
        case (true, true): .newTextsAndPicture
        case (true, false): .newTexts
        case (false, true): .newPicture
        case (false, false): nil
        }
    }

    private func facts(of purchase: ReviewPurchase, change: ReviewItem.Change) -> String {
        let languages = ReviewText.languages(max(purchase.history.newTextLocales.count, 1))
        switch change {
        case .new:
            return [purchase.type?.title, purchase.price].compactMap(\.self).joined(separator: " · ")
        case .newPicture:
            return String(
                localized: "The App Store shows it once Apple approves it. The price stays.", comment: "kind:description · Submit sheet, a new picture"
            )
        case .newTextsAndPicture:
            return String(localized: "Texts in \(languages) and a picture. The price stays.", comment: "kind:description · Submit sheet, 3 languages")
        default:
            return purchase.kind == .subscriptionGroup
                ? String(localized: "The group’s name in \(languages).", comment: "kind:description · Submit sheet, 3 languages")
                : String(localized: "Name and description in \(languages). The price stays.", comment: "kind:description · Submit sheet, 3 languages")
        }
    }

    private func problem(of purchase: ReviewPurchase) -> ReviewItem.Problem? {
        let pricing = SubmissionBlocker.Destination.section(.subscriptionPricing, nil)
        if purchase.hasReviewScreenshot == false {
            return ReviewItem.Problem(
                text: String(localized: "Apple needs a screenshot of the paywall.", comment: "kind:description · Submit sheet, why a purchase can’t go"),
                fixTitle: String(localized: "Add Screenshot…", comment: "kind:button · Submit sheet"), destination: pricing
            )
        }
        guard purchase.state == Self.missingMetadata else { return nil }
        return ReviewItem.Problem(
            text: String(localized: "Apple says something is missing. Check its price and texts.", comment: "kind:description · Submit sheet, a purchase"),
            fixTitle: String(localized: "Open Pricing", comment: "kind:button · Submit sheet"), destination: pricing
        )
    }

    private static func revision(of purchase: ReviewPurchase, version: PurchaseVersion) -> String {
        let texts = version.texts.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value.name)/\($0.value.detail)" }
        let state = [version.id, version.state ?? "", purchase.state ?? "", purchase.price ?? ""]
        return (state + texts + version.pictures.map(\.id).sorted()).joined(separator: "|")
    }

    private var messages: [ReviewItem] {
        snapshot.messages.map { message in
            goesAlone(ReviewItem(
                kind: .retentionMessage, ownerID: message.id, parts: [ReviewItemPart(kind: .retentionMessage, resourceID: message.versionID)],
                name: message.name, change: .retentionMessage,
                facts: String(localized: "People see it when they’re about to cancel.", comment: "kind:description · Submit sheet, a retention message"),
                caution: message.wasRejected ? Self.rejectedText : nil, revision: message.versionID
            ))
        }
    }

    // MARK: - Pages and events

    private var pages: [ReviewItem] {
        snapshot.pages.map { page in
            var item = ReviewItem(
                kind: .productPage, ownerID: page.id, parts: [ReviewItemPart(kind: .productPage, resourceID: page.versionID)],
                name: page.name, change: .productPage, facts: Self.facts(of: page),
                caution: page.wasRejected ? Self.rejectedText : nil,
                revision: "\(page.versionID)|\(page.languages ?? 0)|\(page.screenshots ?? 0)"
            )
            if page.languages == 0 {
                item.problem = ReviewItem.Problem(
                    text: String(localized: "It has no language yet.", comment: "kind:description · Submit sheet, why a page can’t go"),
                    fixTitle: String(localized: "Open the Page", comment: "kind:button · Submit sheet"), destination: item.home
                )
            }
            return goesAlone(item)
        }
    }

    private static func facts(of page: ReviewPage) -> String {
        var facts: [String] = []
        if let languages = page.languages { facts.append(ReviewText.languages(languages)) }
        if let screenshots = page.screenshots {
            switch screenshots {
            case 0:
                facts.append(String(
                    localized: "The app’s own screenshots", comment: "kind:description · Submit sheet, a page without screenshots of its own"
                ))
            case 1: facts.append(String(localized: "1 screenshot", comment: "kind:description · Submit sheet, a page"))
            default: facts.append(String(localized: "\(screenshots) screenshots", comment: "kind:description · Submit sheet, a page"))
            }
        }
        guard !facts.isEmpty else {
            return String(localized: "A page with its own link", comment: "kind:description · Submit sheet, a page not read in full")
        }
        return facts.joined(separator: " · ")
    }

    private var shownEvents: [ReviewItem] {
        guard snapshot.takesPages else { return [] }
        return events.map { event in
            goesAlone(ReviewItem(
                kind: .event, ownerID: event.id, parts: [ReviewItemPart(kind: .event, resourceID: event.id)],
                name: ReleaseViewModel.displayName(of: event), change: .event,
                facts: "\(event.datesText) · \(ReviewText.languages(event.localizations.count))", problem: eventProblems[event.id],
                caution: event.state == .rejected ? Self.rejectedText : eventCautions[event.id],
                revision: "\(event.state)|\(event.schedules.hashValue)|\(event.deepLink ?? "")|\(event.localizations.hashValue)"
            ))
        }
    }

    private var pageTests: [ReviewItem] {
        snapshot.pageTests.map { test in
            let share = test.trafficProportion.map {
                String(localized: "\($0)% of visitors see it. It starts when you say so.", comment: "kind:description · Submit sheet, a page test")
            }
            return goesAlone(ReviewItem(
                kind: .pageTest, ownerID: test.id, parts: [ReviewItemPart(kind: .pageTest, resourceID: test.id)], name: test.name ?? "", change: .pageTest,
                facts: share ?? String(localized: "It starts when you say so.", comment: "kind:description · Submit sheet, a page test"),
                caution: test.state == "REJECTED" ? Self.rejectedText : nil, revision: test.state ?? ""
            ))
        }
    }

    /// One row for all of it: people see one header and one search result.
    private var artwork: [ReviewItem] {
        guard !snapshot.artwork.isEmpty else { return [] }
        let places = snapshot.artwork.reduce(into: Set<ReviewArtwork.Place>()) { $0.formUnion($1.places) }
        let name = places == [.header]
            ? String(localized: "Header artwork", comment: "kind:label · Submit sheet")
            : places == [.search]
            ? String(localized: "Search artwork", comment: "kind:label · Submit sheet")
            : String(localized: "Header and search artwork", comment: "kind:label · Submit sheet")
        let count = snapshot.artwork.count
        return [goesAlone(ReviewItem(
            kind: .image, ownerID: "library",
            parts: snapshot.artwork.map { ReviewItemPart(kind: $0.isVideo ? .video : .image, resourceID: $0.id) }, name: name, change: .artwork,
            facts: count == 1
                ? String(localized: "1 file", comment: "kind:description · Submit sheet, artwork")
                : String(localized: "\(count) files", comment: "kind:description · Submit sheet, artwork"),
            revision: snapshot.artwork.map(\.id).sorted().joined(separator: "|")
        ))]
    }

    /// Something that isn't a purchase: alone once the app is out.
    private func goesAlone(_ item: ReviewItem) -> ReviewItem {
        var item = item
        item.needsVersion = needsFirstVersion
        item.needsVersionReason = needsFirstVersion ? firstVersionText : nil
        return item
    }

    // MARK: - From App Store Connect

    /// What a draft already has and Atlas doesn't offer: put there in App
    /// Store Connect, so it's shown before anything goes with it.
    private func outside(besides offered: Set<ReviewItemPart>) -> [ReviewItem] {
        snapshot.drafts.flatMap(\.activeItems).filter { $0.part.kind != .version && !offered.contains($0.part) }.map { item in
            ReviewItem(
                kind: item.part.kind, ownerID: item.part.resourceID, parts: [item.part],
                name: snapshot.names[item.part] ?? item.name ?? ReviewItemKind.otherName(relationship: ""), change: .outside,
                facts: String(localized: "Already in this review, added in App Store Connect.", comment: "kind:description · Submit sheet"),
                needsVersion: needsFirstVersion, needsVersionReason: needsFirstVersion ? firstVersionText : nil
            )
        }
    }
}
