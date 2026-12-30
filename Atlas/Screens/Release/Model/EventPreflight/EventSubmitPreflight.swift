//
//  EventSubmitPreflight.swift
//  Atlas
//

import Foundation

/// What stops an In-App Event from going to App Review, and what's worth
/// knowing before it goes: what App Store Connect still needs (it refuses
/// the whole submission otherwise; a date that has passed is one),
/// warnings about App Review's time (its card or start within two days),
/// and the ones from the check of its deep link (the app doesn't open it,
/// or the build going is older than the one where it does).
struct EventSubmitPreflight: Hashable, Sendable {
    /// What stops it: the "Before App Review" items still missing.
    var missing: [InAppEventReviewItem] = []
    /// App Review may not approve it before its card or its start: it can
    /// still go.
    var reviewTime: [InAppEventReviewWarning] = []
    var warnings: [String] = []

    var blocks: Bool { !missing.isEmpty }

    /// The preflight of `event`: `items` its "Before App Review" list,
    /// `link` whether the project claims its deep link and what an
    /// assistant found in the code, `build` the version's chosen one,
    /// `reviewTime` the warnings about App Review's time.
    static func check(
        _ event: InAppEvent, items: [InAppEventReviewItem], link: (claim: InAppEventLinkClaim, report: InAppEventDeepLinkReport?),
        build: ReleaseBuild?, appName: String, reviewTime: [InAppEventReviewWarning] = []
    ) -> Self {
        let (claim, report) = link
        var preflight = Self()
        preflight.reviewTime = reviewTime
        // What waits in Review & Push goes first, so it counts; an
        // assistant's suggestion waits for Accept, so it doesn't.
        preflight.missing = items.filter { $0.state != .queued }
        let hasLink = !items.contains { $0.need == .deepLink && $0.state == .missing }
        guard hasLink, !claim.blocksSubmit, let report else { return preflight }
        if !report.opens {
            let first = report.problems.first.map { " \($0)" } ?? ""
            preflight.warnings.append(String(localized: "\(report.client.asSubject) found that \(appName) doesn’t open its deep link yet.\(first)"))
            return preflight
        }
        let isFree = (event.purchaseRequirement ?? .noCostAssociated) == .noCostAssociated
        if isFree, report.needsPremium {
            preflight.warnings.append(String(localized: "Its deep link lands on Premium, but the event is free. App Review rejects that."))
        }
        if let build, report.isNewer(than: build.number) == true, let checked = report.buildNumber {
            preflight.warnings.append(String(localized: "Build \(build.number) is older than the build where \(appName) opens these links (\(checked))."))
        }
        return preflight
    }
}
