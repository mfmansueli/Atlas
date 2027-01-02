//
//  WorkspaceNavigatorSubmitTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Every way to submit opens the one sheet, and what it hands on when it
/// closes: a section, or Review & Push and back.
@MainActor
@Suite("Workspace navigator · Submit")
struct WorkspaceNavigatorSubmitTests {
    @Test func theSheetOpensWhereItsAsked() {
        let navigator = WorkspaceNavigator()
        #expect(!navigator.isSubmitPresented)
        navigator.openSubmit(.item("event.mood"))
        #expect(navigator.isSubmitPresented)
        #expect(navigator.submitIntent == .item("event.mood"))
        navigator.isSubmitPresented = false
        #expect(navigator.submitIntent == nil)
        navigator.isSubmitPresented = true
        #expect(navigator.submitIntent == .version)
    }

    @Test func fixOpensItsSectionOnceTheSheetClosed() {
        let navigator = WorkspaceNavigator()
        navigator.openSubmit()
        navigator.submitExit = .place(.section(.inAppEvents, nil))
        navigator.isSubmitPresented = false
        #expect(navigator.section != .inAppEvents)
        navigator.submitDidClose()
        #expect(navigator.section == .inAppEvents)
        #expect(navigator.submitExit == nil)
    }

    /// Show: what Apple may reject is in the Overview's version card.
    @Test func showingTheRisksOpensTheOverviewsCard() {
        let navigator = WorkspaceNavigator()
        navigator.section = .subscriptionPricing
        navigator.openSubmit()
        navigator.submitExit = .risks
        navigator.isSubmitPresented = false
        navigator.submitDidClose()
        #expect(navigator.section == .overview)
        #expect(navigator.versionRequest != nil)
        #expect(navigator.versionRequest?.action == nil)
        #expect(!navigator.isSubmitPresented)
    }

    /// The footer says Submit… from what was last seen, before the version
    /// is read: a click opened the Overview, which already showed.
    @Test func submitOpensTheSheetBeforeTheVersionIsRead() {
        let navigator = WorkspaceNavigator()
        navigator.openVersion(.submit, isRead: false)
        #expect(navigator.submitIntent == .version)
        #expect(navigator.versionRequest == nil)
    }

    /// Releasing needs the version as App Store Connect has it now.
    @Test(arguments: [VersionStatusSummary.Action.release, .answer, .fix])
    func theOtherButtonsWaitForTheVersion(_ action: VersionStatusSummary.Action) {
        let navigator = WorkspaceNavigator()
        navigator.openVersion(action, isRead: false)
        #expect(navigator.section == .overview)
        #expect(navigator.versionRequest != nil)
        #expect(navigator.versionRequest?.action == nil)
        navigator.openVersion(action, isRead: true)
        #expect(navigator.versionRequest?.action == action)
        #expect(!navigator.isSubmitPresented)
    }

    /// Read Them…: Review & Push, then the list again.
    @Test func readingTheChangesComesBackToTheList() {
        let navigator = WorkspaceNavigator()
        navigator.openSubmit()
        navigator.submitExit = .changes
        navigator.isSubmitPresented = false
        navigator.submitDidClose()
        #expect(navigator.isReviewPresented)
        #expect(!navigator.isSubmitPresented)
        navigator.isReviewPresented = false
        navigator.reviewDidClose()
        #expect(navigator.submitIntent == .list)
        // Only once.
        navigator.isSubmitPresented = false
        navigator.reviewDidClose()
        #expect(!navigator.isSubmitPresented)
    }

    @Test func closingWithoutAnythingToOpenChangesNothing() {
        let navigator = WorkspaceNavigator()
        let section = navigator.section
        navigator.submitExit = .close
        navigator.submitDidClose()
        navigator.submitDidClose()
        #expect(navigator.section == section)
        #expect(!navigator.isReviewPresented)
        #expect(!navigator.isSubmitPresented)
    }
}
