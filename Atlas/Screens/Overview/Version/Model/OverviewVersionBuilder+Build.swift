//
//  OverviewVersionBuilder+Build.swift
//  Atlas
//

import Foundation

// No build is ready: none was sent, Apple isn't done with the newest one,
// or Apple refused it.
extension OverviewVersionBuilder {
    var needsBuild: OverviewVersionContent {
        switch facts.unfinishedBuild?.state {
        case .processing: processingBuild
        case .awaitingUpload: unsentBuild
        case .failed: refusedBuild
        case .complete, nil: noBuild
        }
    }

    private var noBuild: OverviewVersionContent {
        buildContent(title: String(localized: "Upload a build to start \(version)", comment: "kind:title · version card, no build yet"), sentence: uploadSentence)
    }

    /// Apple says nothing about how far it is: neither does the card.
    private var processingBuild: OverviewVersionContent {
        buildContent(
            title: String(localized: "Apple is processing build \(buildNumber)", comment: "kind:title · version card, the build isn’t ready yet"),
            sentence: String(
                localized: "Apple doesn’t say how long it takes. Refresh to check again.", comment: "kind:description · version card, the build isn’t ready yet"
            ),
            opensXcode: false
        )
    }

    private var unsentBuild: OverviewVersionContent {
        buildContent(
            title: String(localized: "Finish uploading build \(buildNumber)", comment: "kind:title · version card, the upload didn’t end"),
            sentence: String(
                localized: "Apple doesn’t have all of it yet. If Xcode has stopped, upload it again.",
                comment: "kind:description · version card, the upload didn’t end"
            )
        )
    }

    private var refusedBuild: OverviewVersionContent {
        buildContent(
            title: String(localized: "Upload a new build for \(version)", comment: "kind:title · version card, Apple refused the newest build"),
            sentence: uploadSentence
        )
    }

    private var uploadSentence: String {
        String(
            localized: "In Xcode: Product → Archive, then Distribute App. Atlas shows it here when it arrives.",
            comment: "kind:description · version card, no build yet"
        )
    }

    private var buildNumber: String { facts.unfinishedBuild?.number ?? "" }

    private func buildContent(title: String, sentence: String, opensXcode: Bool = true) -> OverviewVersionContent {
        let xcode = OverviewVersionButton(
            id: "xcode", title: String(localized: "Open Xcode", comment: "kind:button · version card"), action: .openXcode, isPrimary: true
        )
        return OverviewVersionContent(
            steps: OverviewVersionStep.steps(.preparing), title: title, sentence: sentence, buttons: opensXcode ? [xcode] : [],
            groups: [needsGroup, secondReviewGroup, aloneGroup].compactMap(\.self)
        )
    }

    // MARK: - The row

    /// "Apple couldn’t process build 214", while no other build is ready:
    /// why, and Apple's own words under Details.
    var refusedBuildRow: OverviewRowContent? {
        guard let upload = facts.unfinishedBuild, upload.state == .failed, facts.blockers.contains(.build(isOneReady: false)) else { return nil }
        return OverviewRowContent(
            id: "refusedBuild", tone: .warn, lead: .symbol("shippingbox"),
            title: String(localized: "Apple couldn’t process build \(upload.number)", comment: "kind:title · an Overview row, a build Apple refused"),
            line: upload.uploaded.map { date in
                String(localized: "Uploaded \(AnalyticsText.moment(date, now: facts.now))", comment: "kind:description · a build, 12 minutes ago")
            },
            detail: OverviewRowContent.Detail(
                why: String(localized: "App Review can’t get this build.", comment: "kind:why · an open Overview row, a build Apple refused"),
                next: upload.details == nil
                    ? String(
                        localized: "Apple gave no reason. Upload a new build from Xcode.",
                        comment: "kind:description · an open Overview row, a build Apple refused"
                    )
                    : String(
                        localized: "Fix what Apple says in Details, then upload a new build.",
                        comment: "kind:description · an open Overview row, a build Apple refused"
                    ),
                details: upload.details
            )
        )
    }
}
