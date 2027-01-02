//
//  OverviewDebugStage.swift
//  Atlas
//

#if DEBUG
import Foundation

/// The stores an `ov-` scene starts from, set once: a scene's function
/// runs again on every render.
@MainActor
enum OverviewDebugStage {
    typealias Data = OverviewDebugData

    private static var isSet = false

    static func set(for id: String) {
        guard !isSet else { return }
        isSet = true
        ReviewRiskCenter.shared.load(Data.report(risks(for: id)), for: Data.appID, stays: true)
        OverviewDebugLaunch.pending = launch(for: id)
        ReleaseDebugLaunch.pending = ReleaseDebugLaunch(encryption: .exempt, now: today(for: id))
        switch id {
        case "ov-part": answer(2)
        case "ov-q-check": answer(4)
        case "ov-fixes": RejectionStore.shared.set(Data.rejection)
        case "ov-plan": GrowPlanStore.shared.set(Data.plan())
        case "ov-bar": GrowPlanStore.shared.set(Data.plan())
        case "ov-plan-done":
            GrowPlanStore.shared.set(Data.plan(isUnderWay: true))
            ChangeAppStore.shared.insert(Data.planLink)
        default: break
        }
    }

    /// `ov-due-past` is eight days after Apple's date.
    static func today(for id: String) -> Date {
        guard id == "ov-due-past" else { return SampleReleaseData.today }
        return Calendar.gregorianHere.date(byAdding: .day, value: 8, to: AgeRatingDeadline.lastDay()) ?? .now
    }

    private static func risks(for id: String) -> [ReviewRisk] {
        switch id {
        case "ov-ready", "ov-quiet", "ov-build", "ov-build-refused", "ov-build-processing": []
        default: [Data.whatsNewRisk, Data.linkRisk]
        }
    }

    private static func launch(for id: String) -> OverviewDebugLaunch? {
        switch id {
        case "ov-a-row": OverviewDebugLaunch(row: "risk.whatsNew")
        case "ov-build-refused": OverviewDebugLaunch(row: "refusedBuild")
        case "ov-a-later": OverviewDebugLaunch(row: "waiting.prices", showsEveryRow: true)
        case "ov-err": OverviewDebugLaunch(refreshes: true)
        case "ov-q", "ov-q-check": OverviewDebugLaunch(opens: .questions)
        case "ov-link": OverviewDebugLaunch(opens: .link)
        case "ov-message": OverviewDebugLaunch(opens: .message)
        case "ov-plan-run", "ov-plan-err": OverviewDebugLaunch(opens: .growPlan)
        default: nil
        }
    }

    /// The first questions answered "No", kept on this Mac.
    private static func answer(_ count: Int) {
        let builder = OverviewQuestionBuilder(appName: Data.appName)
        let questions = unanswered.map { builder.question($0) } + [builder.question(.traderStatus)]
        var answers: OverviewQuestionDraftStore.Answers = [:]
        for (index, question) in questions.prefix(count).enumerated() {
            let choice = index == 0 ? question.choices.first : question.choices.last
            answers[question.id] = choice?.id
        }
        OverviewQuestionDraftStore.shared.set(answers, for: Data.appID)
    }

    /// Apple's three new questions.
    static let unanswered: [AgeRatingQuestion] = [.socialMedia, .sharedLocation, .datingAndRelationships]

    // MARK: - Services

    static func services(for id: String) -> WorkspaceServices {
        var services = ReleaseDebugScenes.services(phase(for: id), encryption: .exempt)
        if var information = services.appInformation as? SampleAppInformationServices {
            let isDue = id == "ov-due" || id == "ov-due-past"
            // Out on the App Store, only those two scenes still wait on
            // Apple's questions.
            let asks = isDue || (phase(for: id) == .prepare && !["ov-risks", "ov-ready"].contains(id))
            var content = information.lumenContent ?? SampleAppInformationContent.lumen(versionID: nil)
            if asks {
                for question in isDue ? AgeRatingDeadline.questions : unanswered { content.ageRating.apiValues[question.apiKey] = nil }
            }
            content.ageRating.answers = AgeRatingAnswers(attributes: content.ageRating.apiValues)
            information.lumenContent = content
            information.lumenCompliance = asks && !isDue ? SampleAppInformationContent.traderAsked : SampleAppInformationContent.settledCompliance
            services.appInformation = information
        }
        let notes = services.appInformation.notes
        var kept = notes.notes(for: Data.appID)
        kept.compliance.regulatedMedicalDevice = false
        notes.setNotes(kept, for: Data.appID)
        if var storePage = services.storePage as? SampleStorePageServices {
            storePage.whatsNew = Data.whatsNew(isFixed: risks(for: id).isEmpty)
            services.storePage = storePage
        }
        if var release = services.release as? SampleReleaseServices {
            switch id {
            case "ov-err": release.laterError = .server(statusCode: 503, detail: nil)
            case "ov-err-first": release.error = .server(statusCode: 503, detail: nil)
            case "ov-load": release.neverAnswers = true
            case "ov-build": release.hasNoBuild = true
            case "ov-build-refused": release.tries = BuildTries(builds: [], uploads: [SampleReleaseData.refusedUpload])
            case "ov-build-processing":
                release.tries = BuildTries(builds: SampleReleaseData.builds.filter { $0.processing == .processing }, uploads: SampleReleaseData.uploads)
            default: break
            }
            services.release = release
        }
        return services
    }

    static func phase(for id: String) -> SampleReleasePhase {
        switch id {
        case "ov-waiting": .waiting
        case "ov-review": .review
        case "ov-accepted": .accepted
        case "ov-rejected", "ov-fixes", "ov-message": .rejected
        case "ov-approved": .pending
        case "ov-approved-apple": .processing
        case "ov-phased", "ov-crash": .phased
        case "ov-paused": .paused
        case "ov-live", "ov-due", "ov-due-past", "ov-new", "ov-plan-done", "ov-quiet": .live
        default: .prepare
        }
    }
}
#endif
