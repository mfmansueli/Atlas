//
//  RefreshNavigatorTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The window's Refresh (`WorkspaceNavigator`): it starts, a second click
/// does nothing while it runs, and it ends updated, failed or offline once
/// the app list, the version and the open section are in.
@MainActor
@Suite("Refresh · the window")
struct RefreshNavigatorTests {
    private let then = Date(timeIntervalSince1970: 1_793_000_000)
    private let now = Date(timeIntervalSince1970: 1_793_000_600)

    private func navigator(state: RefreshState = .idle) -> WorkspaceNavigator {
        let navigator = WorkspaceNavigator(section: .storePage)
        navigator.refreshState = state
        navigator.now = { [now] in now }
        return navigator
    }

    private func finishAll(_ navigator: WorkspaceNavigator, problem: RefreshProblem? = nil) {
        for part in RefreshPart.allCases {
            navigator.finishRefresh(part, problem: part == .apps ? problem : nil, refreshCount: navigator.refreshCount)
        }
    }

    @Test func itStartsTurning() {
        let navigator = navigator(state: .updated(then))
        navigator.refresh()
        #expect(navigator.refreshState == .refreshing(lastUpdated: then))
        #expect(navigator.refreshCount == 1)
        #expect(navigator.refreshRun?.waiting == Set(RefreshPart.allCases))
    }

    @Test func aSecondClickDoesNothing() {
        let navigator = navigator()
        navigator.refresh()
        navigator.refresh()
        #expect(navigator.refreshCount == 1)
        finishAll(navigator)
        navigator.refresh()
        #expect(navigator.refreshCount == 2, "once it ended, the button works again")
    }

    @Test func itEndsOnceEveryPartIsIn() {
        let navigator = navigator(state: .updated(then))
        navigator.refresh()
        navigator.finishRefresh(.apps, refreshCount: 1)
        navigator.finishRefresh(.release, refreshCount: 1)
        #expect(navigator.refreshState.isRefreshing)
        navigator.finishRefresh(.section, refreshCount: 1)
        #expect(navigator.refreshState == .updated(now))
        #expect(navigator.refreshRun == nil)
    }

    /// Apple asked for fewer requests and it takes a while: the arrow
    /// stops, and the Refresh still ends by itself.
    @Test func aLongWaitStopsTheArrowUntilItEnds() {
        let navigator = navigator(state: .updated(then))
        navigator.refresh()
        navigator.pauseRefresh()
        #expect(navigator.refreshState == .updated(then), "what shows is from the last good read")
        #expect(navigator.refreshRun != nil)
        finishAll(navigator)
        #expect(navigator.refreshState == .updated(now))
    }

    @Test func aLongWaitWithoutARefreshChangesNothing() {
        let navigator = navigator(state: .offline(since: then))
        navigator.pauseRefresh()
        #expect(navigator.refreshState == .offline(since: then))
    }

    @Test func aFailureSaysWhatShowsIsFromTheLastGoodTime() {
        let navigator = navigator(state: .updated(then))
        let copy = AppleErrorCopy(summary: "Apple didn’t answer. Try again in a minute.", details: "HTTP 503")
        navigator.refresh()
        finishAll(navigator, problem: .failed(copy))
        #expect(navigator.refreshState == .failed(copy, lastUpdated: then))
        #expect(navigator.refreshState.needsStatusLine)
    }

    @Test func offlineKeepsItsTimeThroughTheNextRefresh() {
        let navigator = navigator(state: .updated(then))
        navigator.refresh()
        finishAll(navigator, problem: .offline)
        #expect(navigator.refreshState == .offline(since: then))
        navigator.refresh()
        #expect(navigator.refreshState == .refreshing(lastUpdated: then))
        finishAll(navigator, problem: .offline)
        #expect(navigator.refreshState == .offline(since: then), "still from the last good read")
    }

    @Test func anOldRefreshsPartsAreIgnored() {
        let navigator = navigator()
        navigator.refresh()
        navigator.finishRefresh(.apps, refreshCount: 0)
        #expect(navigator.refreshRun?.finished.isEmpty == true)
    }

    @Test func aPushDuringARefreshRefreshesAgainAfterIt() {
        let navigator = navigator()
        navigator.refresh()
        navigator.refreshAfterChange(.pushed(["lumen": [.storePage]]))
        #expect(navigator.refreshCount == 1)
        finishAll(navigator)
        #expect(navigator.refreshCount == 2, "what the push changed is read")
        #expect(navigator.refreshState.isRefreshing)
        finishAll(navigator)
        #expect(navigator.refreshState == .updated(now))
        #expect(navigator.refreshCount == 2)
    }

    // MARK: - After a push

    /// Only what shows the change reads again; the window hears of it
    /// before the count goes up, so the other sections can keep theirs.
    @Test func afterAPushOnlyWhatShowsTheChangeReadsAgain() {
        let navigator = navigator(state: .updated(then))
        var heard: [RefreshScope] = []
        navigator.willRefresh = { scope, count in
            #expect(count == navigator.refreshCount)
            heard.append(scope)
        }
        let scope = RefreshScope.pushed(["lumen": [.inAppEvents]])
        navigator.refreshAfterChange(scope)
        #expect(navigator.refreshCount == 1)
        #expect(heard == [scope])
        #expect(navigator.refreshes(.inAppEvents, of: "lumen"))
        #expect(!navigator.refreshes(.storePage, of: "lumen"))
        #expect(!navigator.refreshes(.inAppEvents, of: "habitat"))
        finishAll(navigator)
        #expect(navigator.refreshState == .updated(then), "the rest is still from the last Refresh")
        navigator.refresh()
        #expect(navigator.refreshes(.storePage, of: "lumen"))
    }

    @Test func twoPushesDuringARefreshAreReadTogether() {
        let navigator = navigator()
        navigator.refresh()
        navigator.refreshAfterChange(.pushed(["lumen": [.inAppEvents]]))
        navigator.refreshAfterChange(.pushed(["lumen": [.reviews], "habitat": [.nominations]]))
        finishAll(navigator)
        #expect(navigator.refreshCount == 2)
        #expect(navigator.refreshScope == .sections(["lumen": [.inAppEvents, .nominations, .reviews], "habitat": [.nominations]]))
    }

    /// The few reads of a push can't say a window that didn't read is up
    /// to date.
    @Test func afterAFailedRefreshAPushReadsEverything() {
        let copy = AppleErrorCopy(summary: "Apple didn’t answer. Try again in a minute.", details: "HTTP 503")
        for state in [RefreshState.failed(copy, lastUpdated: then), .offline(since: then), .idle] {
            let navigator = navigator(state: state)
            navigator.refreshAfterChange(.pushed(["lumen": [.reviews]]))
            #expect(navigator.refreshScope == .everything)
        }
        let navigator = navigator(state: .updated(then))
        navigator.refresh()
        navigator.refreshAfterChange(.pushed(["lumen": [.reviews]]))
        finishAll(navigator, problem: .failed(copy))
        #expect(navigator.refreshCount == 2)
        #expect(navigator.refreshScope == .everything)
    }

    /// ⌘R while only a change is read isn't lost.
    @Test func refreshDuringAPushsReadComesNext() {
        let navigator = navigator(state: .updated(then))
        navigator.refreshAfterChange(.pushed(["lumen": [.reviews]]))
        navigator.refresh()
        #expect(navigator.refreshCount == 1)
        finishAll(navigator)
        #expect(navigator.refreshCount == 2)
        #expect(navigator.refreshScope == .everything)
        finishAll(navigator)
        #expect(navigator.refreshState == .updated(now))
    }

    @Test func aKeyThatOnlyReadsEndsViewOnly() {
        let navigator = navigator()
        navigator.readOnlyRole = { "Developer" }
        navigator.refresh()
        finishAll(navigator)
        #expect(navigator.refreshState == .readOnly(role: "Developer", lastUpdated: now))
    }

    @Test func theFirstReadSetsTheTime() {
        let navigator = navigator()
        navigator.noteFirstRead(problem: nil)
        #expect(navigator.refreshState == .updated(now))
        navigator.noteFirstRead(problem: .offline)
        #expect(navigator.refreshState == .updated(now), "only the first read")
        let offline = self.navigator()
        offline.noteFirstRead(problem: .offline)
        #expect(offline.refreshState == .offline(since: now))
    }
}
