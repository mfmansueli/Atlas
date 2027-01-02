//
//  VersionStatusSummary+Release.swift
//  Atlas
//

import Foundation

@MainActor
extension VersionStatusSummary.Needs {
    /// What `release` still needs, read as the Overview's card reads it.
    init(
        release: ReleaseViewModel, drafts: OverviewQuestionDraftStore = .shared, risks: ReviewRiskCenter = .shared, putOffs: OverviewPutOffStore = .shared
    ) {
        let appID = release.app.id
        let blockers = release.submissionBlockers
        let questions = OverviewVersionFacts.questions(release: release, blockers: blockers)
        let answered = drafts.answers(for: appID, to: questions).count
        build = blockers.contains(.build(isOneReady: false))
        isProcessingBuild = build && release.status?.tries.latestUnfinished?.state == .processing
        answers = questions.count - answered
        hasAnswersToSave = !questions.isEmpty && answers == 0
        others = OverviewVersionBuilder.otherBlockers(blockers).count
        let primary = release.app.primaryLocale
        hasRisks = (risks.lastReport(for: appID)?.risks ?? []).contains { risk in
            OverviewRiskText.isInTheWay(risk, primary: primary) && !putOffs.isPutOff("risk.\(risk.id)", appID: appID)
        }
    }
}
