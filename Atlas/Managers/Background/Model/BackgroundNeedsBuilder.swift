//
//  BackgroundNeedsBuilder.swift
//  Atlas
//

import Foundation

/// Words the menu bar's "Needs you" lines from each app's facts, in the
/// design's order: what Autopilot waits on, event artwork concepts and
/// purchase pictures to choose from, a version App Review sent back or that can't be submitted
/// yet, an approved version to release, reviews with suggested
/// replies, new Analytics findings, then release actions an assistant
/// proposed and suggestions to accept. With more than one app in the library each
/// detail starts with the app's name, so "6 reviews need a reply" says
/// whose.
enum BackgroundNeedsBuilder {
    static func needs(for apps: [BackgroundAppFacts], namesApps: Bool) -> [BackgroundNeed] {
        var autopilot: [BackgroundNeed] = []
        var artwork: [BackgroundNeed] = []
        var approved: [BackgroundNeed] = []
        var reviews: [BackgroundNeed] = []
        var findings: [BackgroundNeed] = []
        var suggestions: [BackgroundNeed] = []
        for facts in apps {
            let prefix = namesApps ? facts.appName + " · " : ""
            if let turn = facts.autopilotTurn {
                autopilot.append(BackgroundNeed(
                    id: "autopilot-\(facts.appID)",
                    title: title(for: turn, appName: facts.appName),
                    detail: String(localized: "Autopilot waits here"),
                    destination: .section(.screenshots, appID: facts.appID),
                    systemImage: systemImage(for: turn)
                ))
            }
            artwork += artworkNeeds(for: facts, prefix: prefix) + pictureNeeds(for: facts, prefix: prefix)
            approved += versionNeeds(for: facts, prefix: prefix)
            if let version = facts.approvedVersion {
                approved.append(BackgroundNeed(
                    id: "approved-\(facts.appID)",
                    title: String(localized: "\(facts.appName) \(version) was approved"),
                    detail: String(localized: "You chose to release it yourself · Release…"),
                    destination: .version(appID: facts.appID),
                    systemImage: "checkmark.circle"
                ))
            }
            if let crash = facts.crashHeadline {
                approved.append(BackgroundNeed(
                    id: "stability-\(facts.appID)",
                    title: crash,
                    detail: prefix + String(localized: "See the Overview to pause the phased release"),
                    destination: .section(.overview, appID: facts.appID),
                    systemImage: "exclamationmark.triangle"
                ))
            }
            reviews += reviewNeeds(for: facts, prefix: prefix)
            if facts.newFindings > 0 {
                findings.append(BackgroundNeed(
                    id: "findings-\(facts.appID)",
                    title: facts.newFindings == 1
                        ? String(localized: "1 new finding in Analytics")
                        : String(localized: "\(facts.newFindings) new findings in Analytics"),
                    detail: prefix + (facts.firstFindingTitle ?? String(localized: "What to try next, from Apple’s reports")),
                    destination: .section(.analytics, appID: facts.appID),
                    isSuggestion: true,
                    systemImage: "chart.line.uptrend.xyaxis",
                    topic: .findings
                ))
            }
            suggestions += suggestionNeeds(for: facts, prefix: prefix)
        }
        return autopilot + artwork + approved + reviews + findings + suggestions
    }

    /// Events with concepts to choose from.
    private static func artworkNeeds(for facts: BackgroundAppFacts, prefix: String) -> [BackgroundNeed] {
        facts.readyArtwork.map { ready in
            BackgroundNeed(
                id: "event-artwork-\(facts.appID)-\(ready.eventID)",
                title: ready.count == 1
                    ? String(localized: "A concept is ready for “\(ready.eventName)”")
                    : String(localized: "\(ready.count) concepts are ready for “\(ready.eventName)”"),
                detail: prefix + String(localized: "Choose one to finish the event’s images"),
                destination: .eventArtwork(appID: facts.appID, eventID: ready.eventID),
                systemImage: "photo"
            )
        }
    }

    /// Purchases with pictures to choose from, or whose assistant ended
    /// without one.
    private static func pictureNeeds(for facts: BackgroundAppFacts, prefix: String) -> [BackgroundNeed] {
        facts.purchasePictures.map { pictures in
            let hasNone = pictures.count == 0
            let detail = hasNone
                ? String(localized: "Make it again, or choose a file", comment: "kind:description · menu bar Needs you line")
                : String(localized: "Choose the one the App Store shows", comment: "kind:description · menu bar Needs you line")
            return BackgroundNeed(
                id: "purchase-picture-\(facts.appID)-\(pictures.owner.key)",
                title: pictureTitle(pictures),
                detail: prefix + detail,
                destination: .promoted(appID: facts.appID),
                systemImage: hasNone ? "exclamationmark.triangle" : "photo"
            )
        }
    }

    private static func pictureTitle(_ pictures: BackgroundAppFacts.PurchasePictures) -> String {
        switch pictures.count {
        case 0: String(localized: "No picture arrived for “\(pictures.purchaseName)”", comment: "kind:title · menu bar Needs you line")
        case 1: String(localized: "A picture is ready for “\(pictures.purchaseName)”", comment: "kind:title · menu bar Needs you line")
        default:
            String(localized: "\(pictures.count) pictures are ready for “\(pictures.purchaseName)”", comment: "kind:title · menu bar Needs you line")
        }
    }

    /// A version App Review sent back, or one that can't be submitted yet:
    /// both open the version card.
    private static func versionNeeds(for facts: BackgroundAppFacts, prefix: String) -> [BackgroundNeed] {
        var needs: [BackgroundNeed] = []
        if let version = facts.rejectedVersion {
            needs.append(BackgroundNeed(
                id: "rejected-\(facts.appID)",
                title: String(localized: "App Review sent \(facts.appName) \(version) back", comment: "kind:title · menu bar Needs you line"),
                detail: prefix + String(localized: "Fix what it asks, then submit again", comment: "kind:description · menu bar Needs you line"),
                destination: .version(appID: facts.appID),
                systemImage: "arrow.uturn.backward.circle"
            ))
        }
        if let blocked = facts.blockedVersion, !blocked.blockers.isEmpty {
            let phrases = blocked.blockers.map(\.phrase).formatted(.list(type: .and))
            needs.append(BackgroundNeed(
                id: "blocked-\(facts.appID)",
                title: String(localized: "\(facts.appName) \(blocked.versionString) can’t go to App Review yet", comment: "kind:title · menu bar Needs you line"),
                detail: prefix + String(localized: "To submit, \(phrases)."),
                destination: .version(appID: facts.appID),
                systemImage: "exclamationmark.triangle",
                topic: .blocker
            ))
        }
        return needs
    }

    /// Reviews Reply Automatically left for the person, then reviews with
    /// suggested replies.
    private static func reviewNeeds(for facts: BackgroundAppFacts, prefix: String) -> [BackgroundNeed] {
        var reviews: [BackgroundNeed] = []
        if facts.autoReplyNeeds > 0 {
            reviews.append(BackgroundNeed(
                id: "autoreply-\(facts.appID)",
                title: facts.autoReplyNeeds == 1
                    ? String(localized: "1 review needs your reply")
                    : String(localized: "\(facts.autoReplyNeeds) reviews need your reply"),
                detail: prefix + String(localized: "Reply Automatically left them for you"),
                destination: .section(.reviews, appID: facts.appID),
                systemImage: "star.bubble"
            ))
        }
        if facts.reviewReplies > 0 {
            reviews.append(BackgroundNeed(
                id: "reviews-\(facts.appID)",
                title: facts.reviewReplies == 1
                    ? String(localized: "1 review needs a reply")
                    : String(localized: "\(facts.reviewReplies) reviews need a reply"),
                detail: prefix + String(localized: "Replies are suggested in each language"),
                destination: .section(.reviews, appID: facts.appID),
                systemImage: "star.bubble",
                topic: .reviewReplies
            ))
        }
        return reviews
    }

    /// Release actions an assistant proposed for the app, one line each,
    /// then its open suggestions.
    private static func suggestionNeeds(for facts: BackgroundAppFacts, prefix: String) -> [BackgroundNeed] {
        var suggestions: [BackgroundNeed] = []
        for (index, proposal) in facts.releaseProposals.enumerated() {
            suggestions.append(BackgroundNeed(
                id: "release-proposal-\(facts.appID)-\(index)",
                title: String(localized: "\(proposal.client.asSubject) suggests: \(proposal.title)"),
                detail: prefix + String(localized: "Confirm or dismiss it on the version card"),
                destination: .version(appID: facts.appID),
                isSuggestion: true,
                systemImage: "sparkles"
            ))
        }
        if facts.openSuggestions > 0 {
            suggestions.append(BackgroundNeed(
                id: "suggestions-\(facts.appID)",
                title: facts.openSuggestions == 1
                    ? String(localized: "1 suggestion to review")
                    : String(localized: "\(facts.openSuggestions) suggestions to review"),
                detail: prefix + String(localized: "Nothing changes until you accept it"),
                destination: .section(.overview, appID: facts.appID),
                isSuggestion: true,
                systemImage: "sparkles",
                topic: .suggestions
            ))
        }
        return suggestions
    }

    /// "Choose the look for Lumen Journal’s screenshots".
    static func title(for turn: AutopilotTurn, appName: String) -> String {
        switch turn {
        case .pick: String(localized: "Pick the captures for \(appName)’s screenshots")
        case .choose: String(localized: "Choose the look for \(appName)’s screenshots")
        case .review: String(localized: "Review and approve \(appName)’s screenshots")
        }
    }

    /// The symbol of the line Autopilot's turn gets: Choose the Look is
    /// the board's palette; picking captures and reviewing the set follow
    /// the same idea.
    static func systemImage(for turn: AutopilotTurn) -> String {
        switch turn {
        case .pick: "hand.tap"
        case .choose: "paintpalette"
        case .review: "checkmark.rectangle.stack"
        }
    }

    /// The turn `run` waits on: its stage's, but none once Approve All put
    /// the set in Review & Push, where it waits with every other change
    /// (the toolbar's count says so, not "Needs you").
    static func turn(for run: AutopilotRun) -> AutopilotTurn? {
        if run.stage == .ready, run.guidedReview?.isFinished == true { return nil }
        return turn(for: run.stage)
    }

    /// The turn a run's stage waits on: the three checkpoints, and Review
    /// & approve once everything is made.
    static func turn(for stage: AutopilotStage) -> AutopilotTurn? {
        switch stage {
        case .pick: .pick
        case .choose: .choose
        case .watchPreview, .ready: .review
        case .plan, .waiting, .capture, .design, .localize: nil
        }
    }
}
