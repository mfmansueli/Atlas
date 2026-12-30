//
//  AutoReplyAppleModelTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Reply Automatically with Apple's model: it only drafts. Whatever the
/// rule allows, no reply it wrote is scheduled or sent.
@MainActor
@Suite("AutoReply · Apple's model")
struct AutoReplyAppleModelTests {
    private let app = ReviewsTestData.app
    private let now = ReviewsTestData.now

    private func center() -> AutoReplyCenter {
        let center = AutoReplyCenter()
        center.now = { now }
        center.isPro = { true }
        center.notifier = AtlasNotifier(center: nil, preferences: NotificationPreferences(defaults: nil))
        var rule = AutoReplyRule()
        rule.isOn = true
        rule.mode = .sendAllowed
        center.setRule(rule, for: app.id)
        center.update(app.id) { $0.rule.onSince = now.addingTimeInterval(-6 * 86400) }
        return center
    }

    private let happy = ReviewsTestData.review("us5", "US", rating: 5, language: "en", daysAgo: 0.1)

    @Test func theSameReplyWaitsWhenAppleWroteIt() {
        let rule = center().rule(for: app.id)
        let assistant = AutoReplyDecision.state(
            for: happy, text: "Thank you for writing!", topics: [], isUnsure: false, rule: rule, now: now, source: "Claude Code"
        )
        #expect(assistant.isScheduled)
        let apple = AutoReplyDecision.state(
            for: happy, text: "Thank you for writing!", topics: [], isUnsure: false, rule: rule, now: now, source: AppleModelSource.client
        )
        #expect(apple == .needsYou(reason: AutoReplyDecision.appleModelReason))
    }

    @Test func itWritesWhenNothingElseCanAndEveryReplyWaits() async throws {
        let center = center()
        let store = ReviewsTestData.store(reviews: [happy])
        let model = DebugAppleTextModel(state: .ready)
        let apple = AppleModelCenter(model: model)
        apple.isChosen = true
        let writer = AppleReviewWriter(center: apple, autoReply: center)
        let launcher = ClaudeCodeTestFixtures.launcher(assistants: MCPTestFixtures.controller(server: FakeLocalHTTPServer()))
        await center.writeReplies(app: app, reviews: store, launcher: launcher, keyAssistant: nil, apple: writer)

        #expect(model.asked == ["us5"])
        #expect(store.archive(for: app.id).suggestions["us5"]?.source == AppleModelSource.client)
        let draft = try #require(center.archive(for: app.id).drafts["us5"])
        #expect(draft.state.needsYou)
        #expect(draft.state.sendAt == nil)
    }

    @Test func whileItGetsReadyTheStripSaysSo() async {
        let center = center()
        let apple = AppleModelCenter(model: DebugAppleTextModel(state: .gettingReady))
        apple.alsoWritesReplies = true
        let launcher = ClaudeCodeTestFixtures.launcher(assistants: MCPTestFixtures.controller(server: FakeLocalHTTPServer()))
        await center.writeReplies(
            app: app, reviews: ReviewsTestData.store(reviews: [happy]), launcher: launcher, keyAssistant: nil,
            apple: AppleReviewWriter(center: apple, autoReply: center)
        )
        #expect(center.archive(for: app.id).writeProblem == "Waiting for Apple’s model")
        #expect(center.archive(for: app.id).drafts.isEmpty)
    }
}
