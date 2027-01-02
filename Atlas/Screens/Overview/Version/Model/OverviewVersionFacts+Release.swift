//
//  OverviewVersionFacts+Release.swift
//  Atlas
//

import Foundation

extension OverviewVersionFacts {
    /// Reads the version from the models the window keeps; nil until App
    /// Store Connect answered once. The versions beside it are the ones every
    /// page shows (`StoreVersionStore`).
    @MainActor
    init?(
        release: ReleaseViewModel, content: StorePageContent?, report: ReviewRiskReport?, fixed: [OverviewRowContent],
        isPutOff: (OverviewRowContent.ID) -> Bool, drafts: OverviewQuestionDraftStore = .shared, rejections: RejectionStore = .shared,
        appChanges: ChangeAppStore = .shared, reading: ClaudeCodeRun? = nil, client: String
    ) {
        guard let status = release.status else { return nil }
        let appID = release.app.id
        // The next version once it's written for takes the place of one that's
        // out, as in the sidebar and on the pages.
        let draft = release.writtenDraft
        let version = draft?.version.versionString ?? status.version.versionString
        let context = release.versionContext
        self.init(
            appName: release.app.name, version: version, liveVersion: context?.liveNumber, phase: draft == nil ? status.phase : .prepare, now: release.now()
        )
        nextVersion = context?.nextNumber
        self.client = client
        submit = release.submitFacts
        if draft != nil {
            isOnlyHere = true
            waitingChanges = release.pendingCount
            // Apple wants these from the live app, whatever is being written.
            ageRatingDeadline = release.ageRatingDeadline
            questions = Self.questions(release: release)
            answers = drafts.answers(for: appID, to: questions)
            return
        }
        primaryLocale = content?.primaryLocale.code
        sentAt = status.submission?.submitted ?? release.store.date(of: ReleasePhase.waitingForReview.key, versionID: status.version.id)
        canCancel = release.canCancelSubmission
        isCanceling = status.submission?.isCanceling == true
        submission = status.submission
        releaseDate = status.version.timing.date.flatMap { $0 > release.now() ? $0 : nil }
        if status.phase == .rejected {
            rejection = rejections.report(for: appID, version: version)
            isReadingRejection = reading?.isActive == true
        }
        ageRatingDeadline = release.ageRatingDeadline
        questions = Self.questions(release: release)
        answers = drafts.answers(for: appID, to: questions)
        guard status.phase == .prepare else { return }
        blockers = release.submissionBlockers
        unfinishedBuild = status.tries.latestUnfinished
        self.fixed = fixed
        risksCheckedAt = report?.checkedAt
        let hidden = Set(fixed.map(\.id)).union(Self.saidAbove(blockers, information: release.appInformationModel()))
        risks = Self.openRisks(in: report, primary: primaryLocale, hidden: hidden, isPutOff: isPutOff)
        primaryNamesVersion = Self.namesVersion(version, rows: release.whatsNewRows, primary: primaryLocale)
        whatsNewWriter = Self.writer(of: release.whatsNewRows)
        arrivedBuild = Self.arrivedBuild(appChanges.links(appID: appID), selected: release.selectedBuild)
    }

    /// What the last check found that's between the version and Apple, without
    /// what's asked above it, fixed or put off.
    static func openRisks(
        in report: ReviewRiskReport?, primary: String?, hidden: Set<OverviewRowContent.ID>, isPutOff: (OverviewRowContent.ID) -> Bool
    ) -> [ReviewRisk] {
        (report?.risks ?? []).filter { risk in
            let id = "risk.\(risk.id)"
            return OverviewRiskText.isInTheWay(risk, primary: primary) && !hidden.contains(id) && !isPutOff(id)
        }
    }

    /// Risks the version card itself knows better: what "Apple needs this"
    /// asks, and age rating questions answered since the last check.
    @MainActor
    static func saidAbove(_ blockers: [SubmissionBlocker], information: AppInformationViewModel?) -> Set<OverviewRowContent.ID> {
        var said = askedAbove(blockers, compliance: information?.complianceReport)
        if information?.unansweredAgeRatingQuestions?.isEmpty == true { said.insert(riskID(.ageRating, "unanswered")) }
        return said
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

    /// The questions asked here: what the version waits on, or, with
    /// nothing being prepared, the ones Apple wants by a day.
    @MainActor
    static func questions(release: ReleaseViewModel) -> [OverviewQuestion] {
        if release.phase == .prepare { return questions(release: release, blockers: release.submissionBlockers) }
        guard let due = release.ageRatingDeadline else { return [] }
        return questionBuilder(release).questions(unanswered: due.open, compliance: nil)
    }

    /// The questions the version waits on that are answered here.
    @MainActor
    static func questions(release: ReleaseViewModel, blockers: [SubmissionBlocker]) -> [OverviewQuestion] {
        let unanswered = blockers.lazy.compactMap { blocker -> [AgeRatingQuestion]? in
            if case let .ageRating(unanswered) = blocker { return unanswered }
            return nil
        }.first ?? []
        return questionBuilder(release).questions(unanswered: unanswered, compliance: release.appInformationModel()?.complianceReport)
    }

    @MainActor
    private static func questionBuilder(_ release: ReleaseViewModel) -> OverviewQuestionBuilder {
        let ageRating = release.appInformationModel()?.ageRating
        return OverviewQuestionBuilder(appName: release.app.name, ageRating: ageRating?.answers ?? AgeRatingAnswers(), override: ageRating?.override)
    }

    /// Who suggested What's New for every language that has none; nil when
    /// one is still to write.
    static func writer(of rows: [WhatsNewRow]) -> String? {
        let open = rows.filter(\.isMissing)
        let writers = open.compactMap { row -> String? in
            if case let .suggested(suggestion) = row.state { return suggestion.source.assistantName }
            return nil
        }
        return writers.count == open.count ? writers.first : nil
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
