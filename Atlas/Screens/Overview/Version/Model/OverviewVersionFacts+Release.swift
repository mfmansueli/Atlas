//
//  OverviewVersionFacts+Release.swift
//  Atlas
//

import Foundation

extension OverviewVersionFacts {
    /// Reads the version from the models the window keeps; nil until App
    /// Store Connect answered once.
    @MainActor
    init?(
        release: ReleaseViewModel, content: StorePageContent?, report: ReviewRiskReport?, fixed: [OverviewRowContent],
        isPutOff: (OverviewRowContent.ID) -> Bool, drafts: OverviewQuestionDraftStore = .shared, rejections: RejectionStore = .shared,
        appChanges: ChangeAppStore = .shared, reading: ClaudeCodeRun? = nil, client: String
    ) {
        guard let status = release.status else { return nil }
        let appID = release.app.id
        let version = status.version.versionString
        self.init(appName: release.app.name, version: version, liveVersion: Self.liveVersion(content), phase: status.phase, now: release.now())
        self.client = client
        primaryLocale = content?.primaryLocale.code
        sentAt = release.store.date(of: ReleasePhase.waitingForReview.key, versionID: status.version.id) ?? status.submission?.submitted
        canCancel = release.canCancelSubmission
        isCanceling = status.submission?.isCanceling == true
        releaseDate = status.version.timing.date.flatMap { $0 > release.now() ? $0 : nil }
        if status.phase == .rejected {
            rejection = rejections.report(for: appID, version: version)
            isReadingRejection = reading?.isActive == true
        }
        guard status.phase == .prepare else { return }
        blockers = release.submissionBlockers
        questions = Self.questions(release: release, blockers: blockers)
        answers = drafts.answers(for: appID, to: questions)
        self.fixed = fixed
        risksCheckedAt = report?.checkedAt
        let hidden = Set(fixed.map(\.id)).union(Self.askedAbove(blockers, compliance: release.appInformationModel()?.complianceReport))
        risks = (report?.risks ?? []).filter { risk in
            let id = "risk.\(risk.id)"
            return OverviewRiskText.isInTheWay(risk, primary: primaryLocale) && !hidden.contains(id) && !isPutOff(id)
        }
        primaryNamesVersion = Self.namesVersion(version, rows: release.whatsNewRows, primary: primaryLocale)
        arrivedBuild = Self.arrivedBuild(appChanges.links(appID: appID), selected: release.selectedBuild)
    }

    /// Risks that say again what "Apple needs this" already asks: a
    /// question without an answer.
    static func askedAbove(_ blockers: [SubmissionBlocker], compliance: ComplianceReport?) -> Set<OverviewRowContent.ID> {
        var asked: Set<OverviewRowContent.ID> = []
        for blocker in blockers {
            switch blocker {
            case .ageRating: asked.insert(riskID(.ageRating, "unanswered"))
            case .appCompliance:
                if compliance?.state(of: .securityAssessment) == .needsAnswer { asked.insert(riskID(.chinaSecurityAssessment, "unanswered")) }
                if compliance?.state(of: .aiGeneratedContent) == .needsAnswer { asked.insert(riskID(.chinaAIContent, "unanswered")) }
            case let .whatsNew(missing):
                asked.formUnion(missing.map { riskID(.whatsNew, "whatsNew.\($0.code).empty") } + [riskID(.whatsNew, "whatsNew.empty")])
            default: break
            }
        }
        return asked
    }

    private static func riskID(_ check: ReviewRiskCheckID, _ subject: String) -> OverviewRowContent.ID {
        "risk.\(check.rawValue):\(subject)"
    }

    /// The questions the version waits on that are answered here.
    @MainActor
    static func questions(release: ReleaseViewModel, blockers: [SubmissionBlocker]) -> [OverviewQuestion] {
        let unanswered = blockers.lazy.compactMap { blocker -> [AgeRatingQuestion]? in
            if case let .ageRating(unanswered) = blocker { return unanswered }
            return nil
        }.first ?? []
        let information = release.appInformationModel()
        let builder = OverviewQuestionBuilder(
            appName: release.app.name, ageRating: information?.ageRating?.answers ?? AgeRatingAnswers(), override: information?.ageRating?.override
        )
        return builder.questions(unanswered: unanswered, compliance: information?.complianceReport)
    }

    private static func liveVersion(_ content: StorePageContent?) -> String? {
        content?.versions.first(where: \.state.isLive)?.versionString
    }

    private static func namesVersion(_ version: String, rows: [WhatsNewRow], primary: String?) -> Bool {
        guard let text = rows.first(where: { $0.locale.code == primary })?.text else { return false }
        return text.contains(version)
    }

    /// The build with a change Atlas followed, when it's the one chosen.
    private static func arrivedBuild(_ links: [ChangeAppLink], selected: ReleaseBuild?) -> ArrivedBuild? {
        guard let link = links.last(where: { $0.phase == .buildReady }), let build = link.build, build.number == selected?.number else { return nil }
        return ArrivedBuild(number: build.number, uploaded: build.uploaded, summary: link.report?.summary)
    }
}
