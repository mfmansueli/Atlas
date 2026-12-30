//
//  OverviewVersionBuilder+Writing.swift
//  Atlas
//

import Foundation

/// The version card while the next version is only in Atlas (README-DS §20
/// and §21): it's the one being written, the version people have stays,
/// and App Store Connect gets it with a push. What doesn't need it can go
/// to Apple meanwhile.
extension OverviewVersionBuilder {
    var onlyHere: OverviewVersionContent {
        let reviews = facts.liveVersion.map { live in
            OverviewVersionButton(
                id: "reviews", title: String(localized: "See Reviews of \(live)", comment: "kind:button · version card, out for everyone"),
                action: .seeReviews
            )
        }
        return OverviewVersionContent(
            steps: OverviewVersionStep.steps(.preparing),
            title: String(localized: "You’re writing \(version)", comment: "kind:title · version card, a version App Store Connect doesn’t have yet"),
            sentence: onlyHereSentence,
            buttons: [reviews, OverviewVersionButton(id: "finish", title: SubmitListBuilder.finishTitle(version), action: .editNextVersion, isPrimary: true)]
                .compactMap(\.self),
            groups: [pushGroup, secondReviewGroup, aloneGroup].compactMap(\.self)
        )
    }

    private var onlyHereSentence: String {
        guard let live = facts.liveVersion else {
            return String(localized: "Push it before you submit it.", comment: "kind:description · version card, a version only in Atlas")
        }
        return String(
            localized: "\(live) stays on the App Store. Push \(version) before you submit it.",
            comment: "kind:description · version card, a version only in Atlas: 1.4 stays, push 1.5"
        )
    }

    private var pushGroup: OverviewRowGroup {
        let line = switch facts.waitingChanges {
        case 0: String(localized: "What you made for it is on this Mac", comment: "kind:description · an Overview row, a version not pushed")
        case 1: String(localized: "1 change is in Review & Push", comment: "kind:description · an Overview row, a version not pushed")
        default: String(localized: "\(facts.waitingChanges) changes are in Review & Push", comment: "kind:description · an Overview row, a version not pushed")
        }
        return OverviewRowGroup(id: "needs", title: Self.needsTitle, rows: [OverviewRowContent(
            id: "push", tone: .accent, lead: .symbol("arrow.up.circle"),
            title: String(localized: "Push \(version) to App Store Connect", comment: "kind:title · an Overview row, a version only in Atlas"),
            line: line, action: .effect(.reviewPush)
        )])
    }
}
