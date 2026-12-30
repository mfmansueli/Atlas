//
//  NominationSubmittedChangesTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A submitted nomination: everything but its type and apps can change
/// (App Store Connect Help, "Nominate your app for featuring"), and only
/// what changed is sent.
@MainActor
@Suite("Nominations · changes after submitting")
struct NominationSubmittedChangesTests {
    typealias Data = SampleNominationsData

    private let changes = ChangeQueue()
    private let store = NominationsStore()

    private func makeModel(now: Date = Data.now) async -> NominationsViewModel {
        let app = StoreApp(id: Data.lumen, name: "Lumen Journal", bundleID: "dev.example.lumen", sku: nil, primaryLocale: "en-US")
        let model = NominationsViewModel(app: app, services: SampleNominationsServices(), store: store, queue: changes)
        model.now = { now }
        await model.load()
        return model
    }

    private func sent(_ change: PendingChange?) throws -> (attributes: [String: Any], relationships: [String: Any]) {
        let body = try #require(change?.requests.first?.body)
        let data = try #require(try (JSONSerialization.jsonObject(with: body) as? [String: Any])?["data"] as? [String: Any])
        return (data["attributes"] as? [String: Any] ?? [:], data["relationships"] as? [String: Any] ?? [:])
    }

    @Test func aMovedDateIsQueuedAndSentAlone() async throws {
        let model = await makeModel()
        model.update(Data.winterID) { $0.publishEnd = Data.day(2027, 1, 11) }
        let nomination = try #require(model.nomination(Data.winterID))
        #expect(model.canAddToReviewPush(nomination))
        #expect(model.need(nomination).text == "Ready to add to Review & Push")
        #expect(model.addToReviewPush(Data.winterID))
        let change = try #require(model.queued(Data.winterID)[.update])
        #expect(change.title == "Update what Apple has")
        #expect(change.newValue == "Dates")
        let body = try sent(change)
        #expect(Set(body.attributes.keys) == ["publishStartDate", "publishEndDate"])
        #expect(body.relationships.isEmpty)
        #expect(try model.need(#require(model.nomination(Data.winterID))).text == "Waits in Review & Push")
    }

    @Test func itsTypeAndAppsStayAsSubmitted() async throws {
        let model = await makeModel()
        model.update(Data.winterID) { content in
            content.type = .appLaunch
            content.appIDs.append(Data.quiet)
        }
        let nomination = try #require(model.nomination(Data.winterID))
        #expect(nomination.content.type == .newContent)
        #expect(nomination.content.appIDs == [Data.lumen])
        #expect(!model.isEdited(nomination))
        #expect(!model.canAddToReviewPush(nomination))
    }

    @Test func linkedEventsGoWithTheirFlag() async throws {
        let model = await makeModel()
        model.update(Data.winterID) { $0.eventIDs = [] }
        model.addToReviewPush(Data.winterID)
        let body = try sent(model.queued(Data.winterID)[.update])
        #expect(body.attributes["hasInAppEvents"] as? Bool == false)
        #expect(Set(body.relationships.keys) == ["inAppEvents"])
    }

    @Test func aStartThatPassedSinceIsNoProblem() async throws {
        let model = await makeModel(now: Data.day(2026, 12, 28))
        model.update(Data.winterID) { $0.notes = "It went well." }
        let nomination = try #require(model.nomination(Data.winterID))
        #expect(model.problems(nomination).isEmpty)
        // A new start still has to be ahead.
        model.update(Data.winterID) { $0.publishStart = Data.day(2026, 12, 20) }
        #expect(try model.problems(#require(model.nomination(Data.winterID))) == ["The start date has passed. Pick one that hasn’t."])
    }

    @Test func archivingTakesTheUpdateOut() async {
        let model = await makeModel()
        model.update(Data.winterID) { $0.notes = "More." }
        model.addToReviewPush(Data.winterID)
        model.confirmArchive(Data.winterID)
        #expect(Set(model.queued(Data.winterID).keys) == [.archive])
    }

    @Test func anArchivedOneStaysAsItIs() async throws {
        let model = await makeModel()
        model.update(Data.japanID) { $0.name = "Other" }
        #expect(model.nomination(Data.japanID)?.content.name == "Lumen launch in Japan")
        #expect(try !model.canAddToReviewPush(#require(model.nomination(Data.japanID))))
    }

    @Test func editsOfASubmittedOneSurviveARead() async {
        let model = await makeModel()
        model.update(Data.winterID) { $0.notes = "More." }
        await model.load(force: true)
        #expect(model.nomination(Data.winterID)?.content.notes == "More.")
    }
}
