//
//  BackgroundNeedsBuilderTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

@Suite("BackgroundNeedsBuilder")
struct BackgroundNeedsBuilderTests {
    @Test func nothingWaitingIsNoLines() {
        let facts = BackgroundAppFacts(appID: "1", appName: "Lumen Journal")
        #expect(BackgroundNeedsBuilder.needs(for: [facts], namesApps: false).isEmpty)
    }

    @Test func autopilotFirstThenApprovalsReviewsFindingsSuggestions() {
        let lumen = BackgroundAppFacts(
            appID: "1", appName: "Lumen Journal", openSuggestions: 12, approvedVersion: "2.4", reviewReplies: 6,
            newFindings: 1, firstFindingTitle: "German page converts less"
        )
        let tempo = BackgroundAppFacts(appID: "2", appName: "Tempo", autopilotTurn: .choose)
        let needs = BackgroundNeedsBuilder.needs(for: [lumen, tempo], namesApps: true)
        #expect(needs.map(\.title) == [
            "Choose the look for Tempo’s screenshots",
            "Lumen Journal 2.4 was approved",
            "6 reviews need a reply",
            "1 new finding in Analytics",
            "12 suggestions to review",
        ])
        #expect(needs.map(\.destination) == [
            .section(.screenshots, appID: "2"),
            .version(appID: "1"),
            .section(.reviews, appID: "1"),
            .section(.analytics, appID: "1"),
            .section(.overview, appID: "1"),
        ])
        // With more than one app, the details say which.
        #expect(needs[2].detail == "Lumen Journal · Replies are suggested in each language")
        #expect(needs[3].detail == "Lumen Journal · German page converts less")
        #expect(Set(needs.map(\.id)).count == needs.count)
    }

    /// Purchase pictures (board 110) come with event artwork's, and say when
    /// none arrived.
    @Test func purchasePicturesSayHowManyOrThatNoneCame() {
        let annual = PromotedPurchaseOwner(kind: .subscription, id: "1")
        let lifetime = PromotedPurchaseOwner(kind: .inAppPurchase, id: "2")
        var facts = BackgroundAppFacts(appID: "1", appName: "Lumen Journal", approvedVersion: "2.4")
        facts.readyArtwork = [.init(eventID: "winter", eventName: "Winter", count: 3)]
        facts.purchasePictures = [
            .init(owner: annual, purchaseName: "Annual", count: 1), .init(owner: lifetime, purchaseName: "Lifetime", count: 0),
        ]
        let needs = BackgroundNeedsBuilder.needs(for: [facts], namesApps: false)
        #expect(needs.map(\.title) == [
            "3 concepts are ready for “Winter”", "A picture is ready for “Annual”", "No picture arrived for “Lifetime”", "Lumen Journal 2.4 was approved",
        ])
        #expect(needs.map(\.detail).dropFirst().prefix(2) == ["Choose the one the App Store shows", "Make it again, or choose a file"])
        #expect(needs.map(\.systemImage).dropFirst().prefix(2) == ["photo", "exclamationmark.triangle"])
        #expect(needs[1].destination == .promoted(appID: "1"))
        #expect(needs[1].destination.appID == "1")
        #expect(needs[1].needsYou)
        #expect(Set(needs.map(\.id)).count == needs.count)
    }

    /// Board 46 after the SF Symbols pass: every line has its symbol in the
    /// menu's symbol column.
    @Test func everyLineHasItsSymbol() {
        let lumen = BackgroundAppFacts(
            appID: "1", appName: "Lumen Journal", openSuggestions: 12, approvedVersion: "2.4", reviewReplies: 6,
            newFindings: 1, firstFindingTitle: "German page converts less"
        )
        let tempo = BackgroundAppFacts(appID: "2", appName: "Tempo", autopilotTurn: .choose)
        let needs = BackgroundNeedsBuilder.needs(for: [lumen, tempo], namesApps: true)
        #expect(needs.map(\.systemImage) == ["paintpalette", "checkmark.circle", "star.bubble", "chart.line.uptrend.xyaxis", "sparkles"])
        #expect(Set([AutopilotTurn.pick, .choose, .review].map(BackgroundNeedsBuilder.systemImage(for:))).count == 3)
    }

    @Test func oneAppNeedsNoName() {
        let facts = BackgroundAppFacts(appID: "1", appName: "Lumen Journal", openSuggestions: 1, reviewReplies: 1)
        let needs = BackgroundNeedsBuilder.needs(for: [facts], namesApps: false)
        #expect(needs.map(\.title) == ["1 review needs a reply", "1 suggestion to review"])
        #expect(needs.map(\.detail) == ["Replies are suggested in each language", "Nothing changes until you accept it"])
    }

    /// Board 58: reviews Reply Automatically left for the person get their
    /// own line, before the suggested replies.
    @Test func autoReplyNeedsComeBeforeSuggestedReplies() {
        let facts = BackgroundAppFacts(appID: "1", appName: "Lumen Journal", reviewReplies: 3, autoReplyNeeds: 2)
        let needs = BackgroundNeedsBuilder.needs(for: [facts], namesApps: false)
        #expect(needs.map(\.title) == ["2 reviews need your reply", "3 reviews need a reply"])
        #expect(needs.first?.detail == "Reply Automatically left them for you")
        #expect(needs.first?.destination == .section(.reviews, appID: "1"))
    }

    @Test func autopilotWaitsOnThePersonOnlyAtItsTurns() {
        #expect(BackgroundNeedsBuilder.turn(for: .pick) == .pick)
        #expect(BackgroundNeedsBuilder.turn(for: .choose) == .choose)
        #expect(BackgroundNeedsBuilder.turn(for: .watchPreview) == .review)
        #expect(BackgroundNeedsBuilder.turn(for: .ready) == .review)
        for stage in [AutopilotStage.plan, .waiting, .capture, .design, .localize] {
            #expect(BackgroundNeedsBuilder.turn(for: stage) == nil)
        }
        #expect(BackgroundNeedsBuilder.title(for: .pick, appName: "Alba") == "Pick the captures for Alba’s screenshots")
        #expect(BackgroundNeedsBuilder.title(for: .review, appName: "Alba") == "Review and approve Alba’s screenshots")
    }

    @Test func aVersionThatCrashesMoreSendsThePersonToTheOverview() throws {
        let facts = BackgroundAppFacts(appID: "1", appName: "Lumen Journal", crashHeadline: "Version 1.4 crashes 3.2× as often as 1.3.")
        let need = try #require(BackgroundNeedsBuilder.needs(for: [facts], namesApps: true).first { $0.id == "stability-1" })
        #expect(need.title == "Version 1.4 crashes 3.2× as often as 1.3.")
        #expect(need.destination == .section(.overview, appID: "1"))
    }

    /// A rejected version, or one Look for Improvements found blocked,
    /// counts in the menu bar like every other need, and opens the version.
    @Test func aRejectedOrBlockedVersionNeedsYou() {
        var lumen = BackgroundAppFacts(appID: "1", appName: "Lumen Journal")
        lumen.rejectedVersion = "1.4"
        var tempo = BackgroundAppFacts(appID: "2", appName: "Tempo")
        tempo.blockedVersion = .init(versionString: "2.1", blockers: [.ageRating(unanswered: [.wellness, .messaging, .webAccess])])
        let needs = BackgroundNeedsBuilder.needs(for: [lumen, tempo], namesApps: true)
        #expect(needs.map(\.title) == ["App Review sent Lumen Journal 1.4 back", "Tempo 2.1 can’t go to App Review yet"])
        #expect(needs.last?.detail == "Tempo · To submit, answer 3 Age Rating questions.")
        #expect(needs.map(\.destination) == [.version(appID: "1"), .version(appID: "2")])
        let allNeedYou = needs.allSatisfy(\.needsYou)
        #expect(allNeedYou)
    }
}
