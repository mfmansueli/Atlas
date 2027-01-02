//
//  SubmitFacts.swift
//  Atlas
//

import Foundation

/// What the Submit sheet's list is made from: the version being prepared,
/// what else is ready, what Apple already has, and what the person left
/// out. Pure values, so every row of README-DS §21's "When" table is
/// tested without a window.
struct SubmitFacts: Hashable, Sendable {
    /// The version being prepared.
    struct Version: Hashable, Sendable {
        var id: String
        var string: String
        /// The chosen build's number.
        var build: String?
        /// "What’s New in 12 languages, age rating and review notes".
        var line: String
        /// What it still needs: "What’s New is missing in Swedish."
        var problem: ReviewItem.Problem?
        /// "You release 1.4 yourself, a few people at a time".
        var release: String

        var itemID: String { ReviewItem.id(.version, id) }
        var part: ReviewItemPart { ReviewItemPart(kind: .version, resourceID: id) }
    }

    var appName: String
    /// Nil when no version is being prepared.
    var version: Version?
    /// The next version while only Atlas has it: "1.5".
    var draft: String?
    var items: [ReviewItem] = []
    /// Unchecked by the person, the version too (`ReviewItem.id`).
    var leftOut: Set<String> = []
    /// What App Store Connect said when it refused one, by `ReviewItem.id`.
    var refusals: [String: String] = [:]
    var submissions: [VersionSubmission] = []
    /// What each thing in those is called.
    var names: [ReviewItemPart: String] = [:]
    /// The build a rejected version goes again with, when Apple still has
    /// its review.
    var resubmitBuild: String?
    /// The version people have now, "1.3".
    var liveVersion: String?
    var sentFirst: SubmitSentFirst?
    /// App Review's made-up message, once the person chose Show a Rejection
    /// in the Sample App. Nil in an account: Apple's API doesn't give its
    /// message, so the sheet says where it is.
    var sampleMessage: String?
    /// What Apple may reject the version for, as the Overview counts it.
    var riskCount = 0
    /// A list Atlas couldn't read.
    var hasUnread = false
    /// The submission this sheet just sent.
    var justSentID: VersionSubmission.ID?
    var now: Date = .now

    // MARK: - Places

    /// The submission with a version that Apple has.
    var withVersion: VersionSubmission? { submissions.first { $0.takesPlace && $0.versionID != nil } }
    /// The one without.
    var withoutVersion: VersionSubmission? { submissions.first { $0.takesPlace && $0.versionID == nil } }

    /// Where what's checked goes.
    enum Place: Hashable, Sendable {
        case withVersion
        case withoutVersion
        /// Apple has all it takes, or nothing goes without a version yet.
        case none
    }

    var place: Place {
        if isVersionGoing { return .withVersion }
        return withoutVersion == nil && liveVersion != nil ? .withoutVersion : .none
    }

    /// The version could go: nothing missing, and no other one with Apple.
    var canVersionGo: Bool {
        version != nil && version?.problem == nil && withVersion == nil
    }

    var isVersionGoing: Bool {
        guard canVersionGo, let version else { return false }
        return !leftOut.contains(version.itemID)
    }

    /// What stops an item now: its own problem or App Store Connect's words.
    func problem(of item: ReviewItem) -> String? {
        item.problem?.text ?? refusals[item.id]
    }

    /// Whether `item` fits in the review that goes now.
    func fits(_ item: ReviewItem) -> Bool {
        switch place {
        case .withVersion: true
        case .withoutVersion: !item.needsVersion
        case .none: false
        }
    }

    func isGoing(_ item: ReviewItem) -> Bool {
        fits(item) && problem(of: item) == nil && !leftOut.contains(item.id)
    }

    var goingItems: [ReviewItem] { items.filter(isGoing) }

    /// Whether `change`, waiting in Review & Push, is pushed before this
    /// goes: all of them with the version. Without it, only those to what's
    /// checked: what's written for the next version stays there.
    func sendsFirst(_ change: PendingChange) -> Bool {
        isVersionGoing || goingItems.contains { item in
            item.parts.contains { $0.kind.isMade(by: change) } || (item.change == .new && change.section == .subscriptionPricing)
        }
    }

    /// "Submit 5 for Review".
    var goingCount: Int { goingItems.count + (isVersionGoing ? 1 : 0) }

    /// What could go without the version: the Overview's "3 more things
    /// can go without 1.4".
    var readyWithoutVersion: [ReviewItem] {
        guard withoutVersion == nil, liveVersion != nil else { return [] }
        return items.filter { !$0.needsVersion && problem(of: $0) == nil }
    }

    /// "Lumen 1.4".
    func versionName(_ string: String) -> String { "\(appName) \(string)" }

    func name(of item: ReviewSubmissionItem) -> String {
        if let name = names[item.part] { return name }
        guard let name = item.name, !name.isEmpty else { return SubmitInsideBuilder.kindTitle(item.part.kind) }
        return item.part.kind == .version ? versionName(name) : name
    }

    /// "Mood Calendar and 2 more": a submission by its first thing. A new
    /// group goes with its subscription, so it isn't counted.
    func title(of submission: VersionSubmission) -> String {
        let shown = shownItems(of: submission)
        guard let first = shown.first else {
            return String(localized: "A review", comment: "kind:label · Submit sheet, a review Atlas couldn’t look into")
        }
        let name = name(of: first)
        return shown.count == 1 ? name : String(localized: "\(name) and \(shown.count - 1) more", comment: "kind:label · things in a review, the first one named")
    }

    /// Its things as the person counts them: a new group is part of its
    /// subscription, artwork files are one.
    func shownItems(of submission: VersionSubmission) -> [ReviewSubmissionItem] {
        let active = submission.items.filter { !$0.isRemoved }.sorted { $0.part.kind.order < $1.part.kind.order }
        let hasSubscription = active.contains { $0.part.kind == .subscription }
        var hasArtwork = false
        return active.filter { item in
            switch item.part.kind {
            case .subscriptionGroup: return !hasSubscription || names[item.part] != nil || item.state == .rejected
            case .image, .video:
                if item.state == .rejected { return true }
                defer { hasArtwork = true }
                return !hasArtwork
            default: return true
            }
        }
    }
}
