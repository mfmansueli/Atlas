//
//  ReviewPushVersionCountTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Review & Push shows "Create version 2.0" as a row and counts what goes
/// in it: the subtitle, the filters, the buttons, the progress and Activity.
@MainActor
@Suite("Review & Push · counting with a new version")
struct ReviewPushVersionCountTests {
    private typealias Fixtures = NewVersionPushFixtures

    private let queue = ChangeQueue()
    private let viewModel: ReviewPushViewModel

    init() {
        let push = Fixtures.controller(queue, FakePushTransport(remote: [Fixtures.localizations(): Fixtures.english], responses: Fixtures.created))
        viewModel = ReviewPushViewModel(queue: queue, push: push, selectedAppID: "app1", appName: { _ in "Lumen Journal" })
    }

    private func fill() {
        queue.upsert(contentsOf: [
            Fixtures.whatsNew, Fixtures.localized("keywords", "diary,mood"), Fixtures.localized("description", "A private diary."),
        ])
    }

    @Test func theRowIsThereAndTheNumbersSayThree() throws {
        fill()
        #expect(viewModel.visibleChanges.count == 4)
        #expect(viewModel.subtitle.hasPrefix("3 changes"))
        #expect(viewModel.thisAppCount == 3)
        #expect(viewModel.sourceOptions.first?.count == 3)
        #expect(viewModel.allPushCount == 3)
        // They're the version's own fields, under one heading.
        let groups = try #require(viewModel.appGroups.first?.groups)
        #expect(groups.map(\.countText) == ["3 changes"])
        #expect(groups.first?.creations.map(\.fields.count) == [3])
    }

    /// Ticked without its texts, the version is all that's sent.
    @Test func pickedAloneItIsTheChangeSent() {
        fill()
        viewModel.toggle(Fixtures.creation.id)
        #expect(viewModel.selectedPushCount == 1)
        viewModel.toggle(Fixtures.whatsNew.id)
        #expect(viewModel.selectedPushCount == 1, "Now it's a step of the text's")
    }

    @Test func aloneInTheQueueItsHeadingCountsIt() {
        queue.upsert(Fixtures.creation)
        #expect(viewModel.allPushCount == 1)
        #expect(viewModel.subtitle.hasPrefix("1 change"))
        #expect(viewModel.appGroups.first?.groups.first?.countText == "1 change")
    }

    /// The Store Page's own texts are under the version's heading.
    @Test func underOneHeadingTheTextsAreCounted() {
        var text = Fixtures.whatsNew
        text.group = NewAppVersionChangeBuilder.group
        queue.upsert(text)
        #expect(viewModel.appGroups.first?.groups.map(\.countText) == ["1 change"])
    }

    @Test func onlyForImagesItsHeadingSaysItGoesFirst() {
        queue.imagesWait(for: Fixtures.queued)
        #expect(viewModel.appGroups.first?.groups.first?.countText == "Created first")
    }

    @Test func theProgressCountsTheTextsAndShowsTheRow() async throws {
        fill()
        viewModel.push.push(queue.changes)
        await viewModel.push.waitUntilFinished()
        let push = viewModel.push
        #expect(push.items.count == 4)
        #expect(push.totalCount == 3)
        #expect(push.doneCount == 3)
        #expect(push.versionSteps == [Fixtures.creation.id])
        let record = try #require(push.history.records.first)
        #expect(record.succeededCount == 3)
        #expect(!record.title.contains("4"))
    }

    @Test func inTheProgressAStepMovesTheBarAndIsntCounted() {
        var version = PushProgressEntry(id: "v", title: "Version 2.0", kind: .change, state: .done)
        version.isVersionStep = true
        let text = PushProgressEntry(id: "t", title: "What’s New", kind: .change, state: .waiting)
        let summary = PushProgressSummary(entries: [version, text], isRunning: true)
        #expect(summary.totalCount == 1)
        #expect(summary.doneCount == 0)
        #expect(summary.contentsTitle == "1 change")
        #expect(summary.progress == 0.5)
    }

    @Test func activityNamesWhatWentInIt() {
        let texts = [Fixtures.whatsNew, Fixtures.localized("keywords", "diary,mood")]
        #expect(PushRecord.title(for: [Fixtures.creation] + texts) == PushRecord.title(for: texts))
        #expect(PushRecord.title(for: [Fixtures.creation]) == "Store Page · Version 2.0")
    }
}
