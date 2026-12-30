//
//  ReviewItemBuilderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What's ready for App Review, one row at a time: its pill, whether it
/// needs a version of the app, and what it misses.
@Suite("Submit · What's ready")
struct ReviewItemBuilderTests {
    private typealias Texts = PurchaseVersion.Text

    private static let before = Texts(name: "Lumen Plus", detail: "Every prompt")
    private static let after = Texts(name: "Lumen Plus", detail: "Every prompt and the calendar")

    private static func version(
        _ id: String, _ number: Int, _ state: String = "PREPARE_FOR_SUBMISSION", texts: [String: Texts] = [:], picture: String? = nil
    ) -> PurchaseVersion {
        PurchaseVersion(id: id, number: number, state: state, pictures: picture.map { [PromotedTestData.picture($0)] } ?? [], texts: texts)
    }

    /// Approved with `before`; its next version has `texts` and `picture`.
    private static func approved(texts: [String: Texts], picture: String? = nil, state: String = "PREPARE_FOR_SUBMISSION") -> ReviewPurchase {
        ReviewPurchase(
            kind: .subscription, id: "monthly", name: "Lumen Plus Monthly", type: .autoRenewable, state: "APPROVED",
            history: PurchaseVersionHistory([
                version("m1", 1, "APPROVED", texts: ["en-US": before, "de-DE": before]), version("m2", 2, state, texts: texts, picture: picture),
            ])
        )
    }

    private static func new(
        _ type: ReviewPurchaseType = .autoRenewable, state: String = "READY_TO_SUBMIT", hasScreenshot: Bool? = true, group: ReviewPurchase.Group? = nil,
        texts: [String: Texts] = ["en-US": before], picture: String? = nil
    ) -> ReviewPurchase {
        ReviewPurchase(
            kind: type == .autoRenewable ? .subscription : .inAppPurchase, id: "new", name: "Lumen Plus Family", type: type, state: state,
            history: PurchaseVersionHistory([version("n1", 1, texts: texts, picture: picture)]),
            price: "$59.99 a year", group: group, hasReviewScreenshot: hasScreenshot
        )
    }

    private static func snapshot(
        _ purchases: [ReviewPurchase] = [], approvedTypes: Set<ReviewPurchaseType> = [.autoRenewable], live: String? = "1.3",
        submissions: [VersionSubmission] = []
    ) -> ReviewSnapshot {
        ReviewSnapshot(platform: "IOS", submissions: submissions, liveVersion: live, purchases: purchases, approvedTypes: approvedTypes)
    }

    private func items(_ snapshot: ReviewSnapshot) -> [ReviewItem] { ReviewItemBuilder(snapshot: snapshot).items() }

    // MARK: - Approved purchases

    @Test func newTextsOfAnApprovedPurchaseGoWithoutAVersion() throws {
        let item = try #require(items(Self.snapshot([Self.approved(texts: ["en-US": Self.after, "de-DE": Self.before])])).first)
        #expect(item.change == .newTexts)
        #expect(item.changeTitle == "New texts")
        #expect(item.facts == "Name and description in 1 language. The price stays.")
        #expect(!item.needsVersion)
        #expect(item.problem == nil)
        #expect(item.parts == [ReviewItemPart(kind: .subscription, resourceID: "m2")])
    }

    @Test func aPictureSaysSo() {
        let same = ["en-US": Self.before, "de-DE": Self.before]
        #expect(items(Self.snapshot([Self.approved(texts: same, picture: "a")])).map(\.change) == [.newPicture])
        let other = ["en-US": Self.after, "de-DE": Self.after]
        #expect(items(Self.snapshot([Self.approved(texts: other, picture: "a")])).map(\.change) == [.newTextsAndPicture])
    }

    /// Apple makes a next version of a purchase when it's opened: with
    /// nothing new in it, there's nothing to submit.
    @Test func aDraftLikeTheApprovedOneIsntOffered() {
        #expect(items(Self.snapshot([Self.approved(texts: ["en-US": Self.before, "de-DE": Self.before])])).isEmpty)
    }

    @Test func whatAppleRejectedSaysToCheckIt() throws {
        let item = try #require(items(Self.snapshot([Self.approved(texts: ["en-US": Self.after], state: "REJECTED")])).first)
        #expect(item.caution == "Apple rejected it last time. Check it’s fixed.")
        #expect(item.problem == nil)
    }

    /// Apple gives no reason, so it can go again as it is, with what to
    /// check; nothing to say once its picture is another one: here, or
    /// waiting in Review & Push, which Submit pushes before the review.
    @Test func aRejectedPictureSaysWhatToCheckUntilItsReplaced() throws {
        let purchase = Self.approved(texts: ["en-US": Self.before, "de-DE": Self.before], picture: "a", state: "REJECTED")
        var snapshot = Self.snapshot([purchase])
        let rejected = try #require(items(snapshot).first)
        #expect(rejected.caution == "Apple rejected it last time. Check its picture and texts.")
        #expect(rejected.problem == nil)

        let queued = ReviewItemBuilder(snapshot: snapshot, queuedPictures: [PromotedPurchaseOwner(kind: .subscription, id: "monthly")]).items()
        #expect(queued.first?.caution == nil)
        #expect(queued.count == 1)

        snapshot.replacedPictureIDs = ["a"]
        let replaced = try #require(items(snapshot).first)
        #expect(replaced.problem == nil)
        #expect(replaced.caution == nil)
        #expect(replaced.change == .newPicture)
    }

    @Test func whatAppleIsLookingAtIsntOffered() {
        #expect(items(Self.snapshot([Self.approved(texts: ["en-US": Self.after], state: "IN_REVIEW")])).isEmpty)
        #expect(items(Self.snapshot([Self.approved(texts: ["en-US": Self.after], state: "WAITING_FOR_REVIEW")])).isEmpty)
    }

    // MARK: - New purchases

    @Test func aNewSubscriptionGoesAloneOnceAppleApprovedOne() throws {
        let item = try #require(items(Self.snapshot([Self.new()])).first)
        #expect(item.change == .new)
        #expect(item.facts == "Subscription · $59.99 a year")
        #expect(!item.needsVersion)
    }

    /// Each of the four types counts apart.
    @Test(arguments: ReviewPurchaseType.allCases)
    func theFirstOfEachTypeGoesWithAVersion(_ type: ReviewPurchaseType) throws {
        let others = Set(ReviewPurchaseType.allCases).subtracting([type])
        let first = try #require(items(Self.snapshot([Self.new(type)], approvedTypes: others)).first)
        #expect(first.needsVersion)
        #expect(first.needsVersionReason == type.firstText)
        let second = try #require(items(Self.snapshot([Self.new(type)], approvedTypes: [type])).first)
        #expect(!second.needsVersion)
    }

    @Test func aNewGroupGoesWithItsSubscription() throws {
        let group = ReviewPurchase.Group(id: "g", name: "Lumen Plus", history: PurchaseVersionHistory([Self.version("g1", 1)]), isApproved: false)
        let item = try #require(items(Self.snapshot([Self.new(group: group)])).first)
        #expect(item.parts.map(\.kind) == [.subscriptionGroup, .subscription])
        // By itself, a new group isn't a row.
        let alone = ReviewPurchase(kind: .subscriptionGroup, id: "g", name: "Lumen Plus", history: PurchaseVersionHistory([Self.version("g1", 1)]))
        #expect(items(Self.snapshot([alone])).isEmpty)
    }

    /// Its group is with Apple in another review already.
    @Test func aGroupInReviewIsntSentAgain() throws {
        let history = PurchaseVersionHistory([Self.version("g1", 1, "WAITING_FOR_REVIEW")])
        let group = ReviewPurchase.Group(id: "g", name: "Lumen Plus", history: history, isApproved: false)
        let item = try #require(items(Self.snapshot([Self.new(group: group)])).first)
        #expect(item.parts.map(\.kind) == [.subscription])
    }

    @Test func anApprovedGroupsNewNameGoesByItself() throws {
        let group = ReviewPurchase(
            kind: .subscriptionGroup, id: "g", name: "Lumen Plus", history: PurchaseVersionHistory([
                Self.version("g2", 2, texts: ["en-US": Self.after]), Self.version("g1", 1, "APPROVED", texts: ["en-US": Self.before]),
            ])
        )
        let item = try #require(items(Self.snapshot([group])).first)
        #expect(item.facts == "The group’s name in 1 language.")
        #expect(!item.needsVersion)
    }

    @Test func aNewPurchaseNeedsThePaywallsScreenshot() throws {
        let item = try #require(items(Self.snapshot([Self.new(hasScreenshot: false)])).first)
        #expect(item.problem?.text == "Apple needs a screenshot of the paywall.")
        #expect(item.problem?.fixTitle == "Add Screenshot…")
        #expect(item.problem?.destination == .section(.subscriptionPricing, nil))
        // Not read isn't missing.
        #expect(items(Self.snapshot([Self.new(hasScreenshot: nil)])).first?.problem == nil)
    }

    @Test func aPurchaseMissingSomethingSaysSo() {
        #expect(items(Self.snapshot([Self.new(state: "MISSING_METADATA")])).first?.problem != nil)
        // Barely started: it isn't something the review misses.
        #expect(items(Self.snapshot([Self.new(state: "MISSING_METADATA", texts: [:])])).isEmpty)
        #expect(items(Self.snapshot([Self.new(state: "MISSING_METADATA", texts: [:], picture: "a")])).count == 1, "A picture is something")
    }

    // MARK: - Everything else

    @Test func pagesMessagesTestsAndArtworkAreRowsToo() {
        var snapshot = Self.snapshot()
        snapshot.pages = [ReviewPage(id: "p", name: "Private diary", versionID: "p1", languages: 4, screenshots: 20)]
        snapshot.messages = [ReviewMessage(id: "r", name: "Stay", versionID: "r1")]
        snapshot.pageTests = [ProductPageExperiment(id: "t", name: "New icon", platform: "IOS", state: "PREPARE_FOR_SUBMISSION", trafficProportion: 50)]
        snapshot.artwork = [ReviewArtwork(id: "h", isVideo: true, places: [.header]), ReviewArtwork(id: "s", isVideo: false, places: [.search])]
        let items = items(snapshot)
        #expect(items.map(\.changeTitle) == ["Retention message", "Product page", "Page test", "Artwork"])
        #expect(items.map(\.name) == ["Stay", "Private diary", "New icon", "Header and search artwork"])
        #expect(items[1].facts == "4 languages · 20 screenshots")
        #expect(items[3].parts.map(\.kind) == [.video, .image])
        #expect(items[3].facts == "2 files")
        #expect(!items.contains { $0.needsVersion })
        #expect(items.map(\.group) == [.purchases, .pagesAndEvents, .pagesAndEvents, .pagesAndEvents])
    }

    @Test func aPageWithoutALanguageCantGo() {
        var snapshot = Self.snapshot()
        snapshot.pages = [ReviewPage(id: "p", name: "Private diary", versionID: "p1", languages: 0)]
        #expect(items(snapshot).first?.problem?.text == "It has no language yet.")
    }

    /// Before the app's first version is approved, nothing goes alone.
    @Test func everythingWaitsForTheFirstVersion() {
        var snapshot = Self.snapshot([Self.approved(texts: ["en-US": Self.after])], live: nil)
        snapshot.pages = [ReviewPage(id: "p", name: "Private diary", versionID: "p1")]
        #expect(!items(snapshot).contains { !$0.needsVersion })
    }

    @Test func whatAppleHasIsntOfferedAgain() {
        let sent = VersionSubmission(id: "s", state: "WAITING_FOR_REVIEW", items: [
            ReviewSubmissionItem(id: "i", kind: .subscription, resourceID: "m2", state: .readyForReview),
        ])
        #expect(items(Self.snapshot([Self.approved(texts: ["en-US": Self.after])], submissions: [sent])).isEmpty)
    }

    /// Something put in a draft in App Store Connect is a row of its own.
    @Test func whatsInADraftFromElsewhereShows() throws {
        let draft = VersionSubmission(id: "s", state: "READY_FOR_REVIEW", items: [
            ReviewSubmissionItem(id: "i1", kind: .subscription, resourceID: "m2", state: .readyForReview),
            ReviewSubmissionItem(id: "i2", kind: .other, resourceID: "gc1", state: .readyForReview, name: "Game Center achievement"),
        ])
        let items = items(Self.snapshot([Self.approved(texts: ["en-US": Self.after])], submissions: [draft]))
        #expect(items.count == 2)
        let outside = try #require(items.last)
        #expect(outside.change == .outside)
        #expect(outside.name == "Game Center achievement")
        #expect(outside.facts == "Already in this review, added in App Store Connect.")
    }
}
