//
//  ChangeAppStoreTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Change the App…'s changes (board 100), from the finding or step that
/// asked for one to the build that includes it: its branch, the report,
/// a run that ended without one, the build watch, and the file on disk.
@MainActor
@Suite("Change the App · store")
struct ChangeAppStoreTests {
    private let start = LoopDebugData.createdAt

    private func store() -> ChangeAppStore {
        let store = ChangeAppStore()
        store.now = { start }
        return store
    }

    private func run(_ linkID: String, phase: ClaudeCodeRun.Phase, id: UUID = UUID()) -> ClaudeCodeRun {
        var run = ClaudeCodeRun(
            id: id, appID: LoopDebugData.appID, appName: "Lumen Journal", purpose: .changeApp(linkID: linkID), prompt: "Change",
            workingDirectory: LoopDebugData.folder, startedAt: start, endedAt: start.addingTimeInterval(90)
        )
        run.phase = phase
        return run
    }

    @Test func aChangeGetsItsOwnBranch() {
        let store = store()
        let first = store.begin(LoopDebugData.request, folder: LoopDebugData.folder, baseBranch: "main")
        let second = store.begin(LoopDebugData.request, folder: LoopDebugData.folder, baseBranch: "main")
        #expect(first.branch == "atlas/free-week-onboarding")
        #expect(second.branch == "atlas/free-week-onboarding-2")
        #expect(first.phase == .running)
        #expect(store.link(forStep: "step-2", appID: LoopDebugData.appID)?.id == second.id)
    }

    @Test func presentingFindsTheChangeMadeBefore() {
        let store = store()
        store.present(LoopDebugData.request)
        #expect(store.presented?.linkID == nil)
        let link = store.begin(LoopDebugData.request, folder: LoopDebugData.folder, baseBranch: nil)
        #expect(store.presented?.linkID == link.id)
        store.presented = nil
        store.present(LoopDebugData.request)
        #expect(store.presented?.linkID == link.id)
    }

    @Test func aReportMovesTheChangeOn() {
        let store = store()
        let link = store.begin(LoopDebugData.request, folder: LoopDebugData.folder, baseBranch: "main")
        #expect(store.report(LoopDebugData.changed, linkID: link.id))
        #expect(store.link(link.id)?.phase == .changed)
        #expect(store.report(LoopDebugData.changed, linkID: "nope") == false)
        let failing = store.begin(LoopDebugData.request, folder: LoopDebugData.folder, baseBranch: "main")
        store.report(LoopDebugData.failed, linkID: failing.id)
        #expect(store.link(failing.id)?.phase == .failed)
    }

    @Test func aRunThatEndsWithoutAReportFailedOrStopped() {
        let store = store()
        let runID = UUID()
        let link = store.begin(LoopDebugData.request, folder: LoopDebugData.folder, baseBranch: "main")
        store.attach(runID: runID, to: link.id)
        store.runEnded(run(link.id, phase: .finished, id: runID))
        #expect(store.link(link.id)?.phase == .failed)
        #expect(store.link(link.id)?.runProblem == "Claude Code ended without saying what changed.")

        let stopped = store.begin(LoopDebugData.request, folder: LoopDebugData.folder, baseBranch: "main")
        store.attach(runID: runID, to: stopped.id)
        store.runEnded(run(stopped.id, phase: .stopped, id: runID))
        #expect(store.link(stopped.id)?.phase == .stopped)
    }

    @Test func aRunThatReportedKeepsItsReport() {
        let store = store()
        let runID = UUID()
        let link = store.begin(LoopDebugData.request, folder: LoopDebugData.folder, baseBranch: "main")
        store.attach(runID: runID, to: link.id)
        store.report(LoopDebugData.changed, linkID: link.id)
        store.runEnded(run(link.id, phase: .finished, id: runID))
        #expect(store.link(link.id)?.phase == .changed)
        // Another run's end leaves it alone.
        store.attach(runID: runID, to: link.id)
        store.runEnded(run(link.id, phase: .failed(.claudeError("Overloaded"))))
        #expect(store.link(link.id)?.phase == .running)
    }

    @Test func closingTheDiffWaitsForABuildAndTheFirstNewerOneIncludesIt() {
        let store = store()
        let link = store.begin(LoopDebugData.request, folder: LoopDebugData.folder, baseBranch: "main")
        store.report(LoopDebugData.changed, linkID: link.id)
        store.followBuild(link.id)
        #expect(store.waiting(appID: LoopDebugData.appID).map(\.id) == [link.id])
        let finished = LoopDebugData.changed.reportedAt
        let old = ReleaseBuild(id: "b44", number: "44", uploaded: finished.addingTimeInterval(-60), processing: .valid)
        #expect(store.match(builds: [old], version: "1.4", appID: LoopDebugData.appID) == false)
        let new = ReleaseBuild(id: "b45", number: "45", uploaded: finished.addingTimeInterval(3600), processing: .processing)
        #expect(store.match(builds: [new, old], version: "1.4", appID: LoopDebugData.appID))
        let ready = store.link(link.id)
        #expect(ready?.phase == .buildReady)
        #expect(ready?.followTitle == "Build 45 includes the fix")
        #expect(ready?.submitTitle == "Submit 1.4 for Review…")
        #expect(store.waiting(appID: LoopDebugData.appID).isEmpty)
    }

    @Test func onlyAChangedLinkFollowsABuild() {
        let store = store()
        let link = store.begin(LoopDebugData.request, folder: LoopDebugData.folder, baseBranch: "main")
        store.followBuild(link.id)
        #expect(store.link(link.id)?.phase == .running)
    }

    @Test func couldNotStartSaysSoInTheSheet() {
        let store = store()
        let link = store.begin(LoopDebugData.request, folder: LoopDebugData.folder, baseBranch: "main")
        store.couldNotStart(link.id, reason: "Copied.")
        #expect(store.link(link.id)?.phase == .failed)
        #expect(store.link(link.id)?.runProblem == "Copied.")
    }

    @Test func changesAreKeptOnDisk() {
        let directory = FileManager.default.temporaryDirectory.appending(path: "ChangeAppStoreTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = ChangeAppStore(directory: directory)
        store.insert(LoopDebugData.link(.waitingForBuild))
        let reopened = ChangeAppStore(directory: directory)
        #expect(reopened.link("change-debug")?.phase == .waitingForBuild)
        #expect(reopened.link("change-debug")?.report?.files.count == 3)
    }
}
#endif
