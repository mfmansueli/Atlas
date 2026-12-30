//
//  SampleSharedStoresTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Start Over takes the sample app's part out of the stores every window
/// shares, and leaves the other apps' alone; Undo puts it back.
@MainActor
@Suite("Sample App · shared stores")
struct SampleSharedStoresTests {
    private let lumen = SampleApps.AppID.lumen

    @Test func aRowPutOffComesBackWithUndo() {
        let store = OverviewPutOffStore()
        store.putOff("row", appID: lumen)
        store.putOff("row", appID: "another")
        let undo = store.takeOut(lumen)
        #expect(!store.isPutOff("row", appID: lumen))
        #expect(store.isPutOff("row", appID: "another"))
        undo()
        #expect(store.isPutOff("row", appID: lumen))
        #expect(store.isPutOff("row", appID: "another"))
    }

    @Test func theRejectionsFixesComeBackWithUndo() {
        let store = RejectionStore()
        let report = SampleRejection.report(version: "1.4")
        store.set(report)
        let undo = store.takeOut(lumen)
        #expect(store.reports[lumen] == nil)
        undo()
        #expect(store.reports[lumen] == report)
    }

    @Test func undoRemovesWhatCameAfter() {
        let store = RejectionStore()
        let undo = store.takeOut(lumen)
        store.set(SampleRejection.report(version: "1.4"))
        undo()
        #expect(store.reports[lumen] == nil)
    }

    @Test func theAnswersNotSavedYetComeBackWithUndo() {
        let store = OverviewQuestionDraftStore(defaults: nil)
        store.set(["question": "yes"], for: lumen)
        let undo = store.takeOut(lumen)
        #expect(store.answers(for: lumen).isEmpty)
        undo()
        #expect(store.answers(for: lumen) == ["question": "yes"])
    }

    @Test func theAutoReplyRuleComesBackWithUndo() {
        let store = AutoReplyCenter()
        var rule = store.rule(for: lumen)
        rule.isOn = true
        store.setRule(rule, for: lumen)
        let undo = store.takeOut(lumen)
        #expect(!store.rule(for: lumen).isOn)
        undo()
        #expect(store.rule(for: lumen).isOn)
    }
}
