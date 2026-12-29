//
//  PushProgressStepTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What a push row shows when it's opened: the change's steps with their
/// state, and the countries of each.
@MainActor
@Suite("Push progress steps")
struct PushProgressStepTests {
    private static var newSubscription: PushItem {
        let change = NewSubscriptionChangeBuilder(app: NewSubscriptionChangeBuilderTests.app).change(for: NewSubscriptionChangeBuilderTests.monthly())
        return PushItem(change: IntroductoryOfferChangeBuilder.attaching(
            NewIntroductoryOffer(mode: .freeTrial, duration: .oneWeek), to: change, source: .you
        ))
    }

    private static let prices = 4

    @Test func aNewSubscriptionsStepsAreNamed() {
        let steps = PushProgressStep.steps(of: Self.newSubscription)
        #expect(steps.map(\.title) == ["Subscription", "Group name", "Texts", "Availability", "Prices", "Introductory offer"])
        #expect(steps.allSatisfy { $0.state == .waiting })
        #expect(PushProgressStep.canOpen(Self.newSubscription))
    }

    @Test func aReplacedOfferHasTwoSteps() {
        let trial = NewIntroductoryOffer(mode: .freeTrial, duration: .twoWeeks)
        let change = IntroductoryOfferChangeBuilder(app: IntroductoryOfferChangeBuilderTests.app).change(
            for: trial, subscription: IntroductoryOfferChangeBuilderTests.monthly, replacing: "Free for 1 week"
        )
        #expect(PushProgressStep.steps(of: PushItem(change: change)).map(\.title) == ["Old introductory offer", "Introductory offer"])
    }

    @Test func oneRequestHasNothingToOpen() {
        let item = PushItem(change: PushFixtures.listing("subtitle"))
        #expect(!PushProgressStep.canOpen(item))
    }

    @Test func theStepOnItsWayIsTheFirstNotSent() {
        var item = Self.newSubscription
        item.status = .sending
        (0..<Self.prices).forEach { item.noteSent($0) }
        item.parts[Self.prices] = Self.parts(done: ["USA"], waiting: ["BRA", "IND", "GBR"])
        let steps = PushProgressStep.steps(of: item)
        #expect(steps.map(\.state) == [.done, .done, .done, .done, .sending, .waiting])
        #expect(steps[4].countText == "1 of 4")
        // Four whole steps and a quarter of the fifth, of six.
        #expect(abs(PushProgressStep.fraction(of: item) - 4.25 / 6) < 0.001)
        #expect(PushProgressEntry(item: item, artwork: nil).fraction == PushProgressStep.fraction(of: item))
    }

    @Test func onceItFailedTheRestWasntSent() {
        var item = Self.newSubscription
        (0..<Self.prices).forEach { item.noteSent($0) }
        var parts = Self.parts(done: ["USA"], waiting: ["BRA", "IND"])
        parts.apply(.changed(["BRA"], .failed("409")))
        item.parts[Self.prices] = parts
        item.status = .failed("409")
        let steps = PushProgressStep.steps(of: item)
        #expect(steps[3].state == .done)
        #expect(steps[4].state == .failed("409"))
        #expect(steps[4].parts?.parts.map(\.state) == [.done, .failed("409"), .notSent])
        #expect(steps[4].countText == "1 of 3 · 1 failed")
        #expect(steps[5].state == .notSent)
        #expect(PushProgressEntry(item: item, artwork: nil).fraction == 0, "The row ended, so it counts whole")
    }

    @Test func aPushedChangeIsDoneInEveryStep() {
        var item = Self.newSubscription
        item.status = .done
        #expect(PushProgressStep.steps(of: item).allSatisfy { $0.state == .done })
        #expect(PushProgressStep.fraction(of: item) == 1)
    }

    private static func parts(done: [String], waiting: [String]) -> PushStepParts {
        var parts = PushStepParts(.countries)
        parts.apply(.listed(done + waiting, done: Set(done)))
        return parts
    }

    // MARK: - Open and closed

    @Test func aRowKeepsWhatThePersonChose() {
        var disclosures = PushProgressDisclosures()
        #expect(!disclosures.isOpen("a", startsOpen: false))
        #expect(disclosures.isOpen("a", startsOpen: true))
        disclosures.toggle("a", startsOpen: true)
        #expect(!disclosures.isOpen("a", startsOpen: true))
        disclosures.toggle("a", startsOpen: true)
        #expect(disclosures.isOpen("a", startsOpen: false), "Open because they opened it")
        #expect(!disclosures.isOpen(PushProgressDisclosures.stepID(4, of: "a"), startsOpen: false))
    }
}
