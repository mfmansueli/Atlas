//
//  SubmitDebugStage.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Where App Review stands in a `su-` scene, set once: a scene's function
/// runs again on every render, and pressing a button moves it on.
@MainActor
enum SubmitDebugStage {
    private typealias Snapshots = SampleReviewSnapshots

    private static var states: [String: SampleReleaseState] = [:]
    private static var hasRisks = false

    /// What Apple may reject 1.4 for, as the last check found it.
    static func setRisks() {
        guard !hasRisks else { return }
        hasRisks = true
        let risks = [OverviewDebugData.whatsNewRisk, OverviewDebugData.linkRisk]
        ReviewRiskCenter.shared.load(OverviewDebugData.report(risks), for: DebugFixtures.AppID.lumen)
    }

    static func state(for id: String) -> SampleReleaseState {
        if let state = states[id] { return state }
        let state = make(id)
        states[id] = state
        return state
    }

    private static func make(_ id: String) -> SampleReleaseState {
        switch id {
        case "su-problem":
            SampleReleaseState(.prepare, review: Snapshots.snapshot(purchases: [Snapshots.family(hasScreenshot: false), Snapshots.monthly]))
        case "su-nover":
            SampleReleaseState(.prepare, review: Snapshots.snapshot(purchases: [Snapshots.monthly]))
        case "su-review":
            SampleReleaseState(.review, review: Snapshots.snapshot(submissions: [Snapshots.version()], purchases: [Snapshots.monthly]))
        case "su-full":
            SampleReleaseState(.review, review: Snapshots.snapshot(
                submissions: [Snapshots.version(with: [Snapshots.familyPart]), Snapshots.alone], pages: [Snapshots.diary, Snapshots.winter]
            ))
        case "su-in", "su-sent":
            SampleReleaseState(.waiting, review: Snapshots.snapshot(submissions: [Snapshots.together(state: "WAITING_FOR_REVIEW")]))
        case "su-reject", "su-reject-ov", "su-take":
            SampleReleaseState(.accepted, review: Snapshots.snapshot(
                submissions: [Snapshots.together(state: "UNRESOLVED_ISSUES", mood: .rejected, others: .accepted)]
            ))
        case "su-reject-version":
            SampleReleaseState(.rejected, review: Snapshots.snapshot(submissions: [rejectedVersion]))
        case "su-out":
            SampleReleaseState(
                .pending, review: Snapshots.snapshot(purchases: [], pages: []), finished: Snapshots.together(state: "COMPLETE", mood: nil, others: .approved)
            )
        case "su-none":
            SampleReleaseState(.live, review: Snapshots.snapshot(purchases: [], pages: [], liveVersion: SampleReleaseData.versionString))
        case "su-draft", "su-draft-list":
            SampleReleaseState(.live, review: Snapshots.snapshot(purchases: [Snapshots.monthly], liveVersion: SampleReleaseData.versionString))
        default:
            SampleReleaseState(.prepare, review: Snapshots.snapshot())
        }
    }

    /// 1.4 rejected; what went with it was accepted.
    private static let rejectedVersion: VersionSubmission = {
        var submission = Snapshots.together(state: "UNRESOLVED_ISSUES", mood: .accepted, others: .accepted)
        submission.items[0].state = .rejected
        return submission
    }()

    static func launch(for id: String) -> ReleaseDebugLaunch {
        var launch = ReleaseDebugLaunch(encryption: .exempt)
        switch id {
        case "su-ov", "su-review", "su-reject-ov", "su-draft": break
        case "su-nover", "su-draft-list": launch.opens = .list
        case "su-full": launch.opens = .list
        case "su-in", "su-reject", "su-reject-version": launch.opens = .inside(Snapshots.withVersionID)
        case "su-take":
            launch.opens = .inside(Snapshots.withVersionID)
            launch.sheetActions = [.askTakeOut(Snapshots.withVersionID, Snapshots.moodItemID)]
        case "su-less":
            launch.opens = .version
            launch.sheetActions = [.toggle(ReviewItem.id(.productPage, Snapshots.diary.id))]
        case "su-bld", "su-bld-refused":
            launch.opens = .version
            launch.sheetActions = [.changeBuild]
        case "su-rel":
            launch.opens = .version
            launch.sheetActions = [.changeRelease]
        case "su-enc":
            launch.opens = .version
            launch.encryption = nil
        case "su-sent":
            launch.sentReviewID = Snapshots.withVersionID
            launch.message = ReleaseViewModel.sentText(5)
        case "su-out":
            launch.message = ReleaseViewModel.takenOutText("Mood Calendar", place: AppWorkspaceSection.inAppEvents.title)
        default: launch.opens = .version
        }
        return launch
    }
}
#endif
