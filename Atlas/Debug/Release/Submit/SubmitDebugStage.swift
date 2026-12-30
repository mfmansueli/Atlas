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
    private typealias Snapshots = DebugReviewSnapshots

    private static var states: [String: DebugReleaseState] = [:]
    private static var hasRisks = false

    /// What Apple may reject 1.4 for, as the last check found it.
    static func setRisks() {
        guard !hasRisks else { return }
        hasRisks = true
        let risks = [OverviewDebugData.whatsNewRisk, OverviewDebugData.linkRisk]
        ReviewRiskCenter.shared.load(OverviewDebugData.report(risks), for: DebugFixtures.AppID.lumen)
    }

    static func state(for id: String) -> DebugReleaseState {
        if let state = states[id] { return state }
        let state = make(id)
        states[id] = state
        return state
    }

    private static func make(_ id: String) -> DebugReleaseState {
        switch id {
        case "su-problem":
            DebugReleaseState(.prepare, review: Snapshots.snapshot(purchases: [Snapshots.family(hasScreenshot: false), Snapshots.monthly]))
        case "su-nover":
            DebugReleaseState(.prepare, review: Snapshots.snapshot(purchases: [Snapshots.monthly]))
        case "su-review":
            DebugReleaseState(.review, review: Snapshots.snapshot(submissions: [Snapshots.version()], purchases: [Snapshots.monthly]))
        case "su-full":
            DebugReleaseState(.review, review: Snapshots.snapshot(
                submissions: [Snapshots.version(with: [Snapshots.familyPart]), Snapshots.alone], pages: [Snapshots.diary, Snapshots.winter]
            ))
        case "su-in", "su-sent":
            DebugReleaseState(.waiting, review: Snapshots.snapshot(submissions: [Snapshots.together(state: "WAITING_FOR_REVIEW")]))
        case "su-reject", "su-reject-ov", "su-take":
            DebugReleaseState(.accepted, review: Snapshots.snapshot(
                submissions: [Snapshots.together(state: "UNRESOLVED_ISSUES", mood: .rejected, others: .accepted)]
            ))
        case "su-reject-version":
            DebugReleaseState(.rejected, review: Snapshots.snapshot(submissions: [rejectedVersion]))
        case "su-out":
            DebugReleaseState(
                .pending, review: Snapshots.snapshot(purchases: [], pages: []), finished: Snapshots.together(state: "COMPLETE", mood: nil, others: .approved)
            )
        case "su-none":
            DebugReleaseState(.live, review: Snapshots.snapshot(purchases: [], pages: [], liveVersion: DebugReleaseData.versionString))
        case "su-draft", "su-draft-list":
            DebugReleaseState(.live, review: Snapshots.snapshot(purchases: [Snapshots.monthly], liveVersion: DebugReleaseData.versionString))
        default:
            DebugReleaseState(.prepare, review: Snapshots.snapshot())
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
        case "su-bld":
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
