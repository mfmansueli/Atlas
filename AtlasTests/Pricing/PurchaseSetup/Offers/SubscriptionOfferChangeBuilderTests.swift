//
//  SubscriptionOfferChangeBuilderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Promotional offers, win-back offers and offer codes in Review & Push:
/// each its own change in the subscription's group, carrying the requests
/// the push sends, what Restore Previous Values sends back and the value
/// checked first.
@MainActor
@Suite("Subscription offer changes")
struct SubscriptionOfferChangeBuilderTests {
    static let app = NewSubscriptionChangeBuilderTests.app
    static let monthly = IntroductoryOfferChangeBuilderTests.monthly
    static let paid = OfferTerms(
        mode: .payAsYouGo, duration: .oneMonth, numberOfPeriods: 3, price: Decimal(string: "4.99"),
        territories: .chosen(["USA", "BRA"]), territoryPrices: ["BRA": Decimal(string: "9.90") ?? 0]
    )
    static let start = NewIntroductoryOffer.day(from: "2026-12-01") ?? .now

    private func data(_ request: PushRequest) throws -> [String: Any] {
        try #require(PushPagedRead.body(of: request)?["data"] as? [String: Any])
    }

    private func attributes(_ request: PushRequest) throws -> [String: Any] {
        try #require(data(request)["attributes"] as? [String: Any])
    }

    // MARK: - Promotional offers

    @Test func aPromotionalOfferIsCreatedWithItsTermsAndPricePlan() throws {
        let offer = NewPromotionalOffer(name: " Come back ", identifier: "come_back", terms: Self.paid)
        let change = PromotionalOfferChangeBuilder(app: Self.app).change(
            for: offer, subscription: Self.monthly, source: .assistant(client: "Claude Code"), evidence: ["Paywall.swift:12"]
        )
        #expect(change.id == PromotionalOfferChangeBuilder.changeID(appID: "app1", productID: Self.monthly.productID, identifier: "come_back"))
        #expect(PromotionalOfferChangeBuilder.owns(change))
        #expect(PurchaseSetupQueue.isSetup(change))
        #expect(SubscriptionOfferChanges.kind(of: change) == .promotional)
        #expect(change.groupID == "sub1")
        #expect(change.section == .subscriptionPricing)
        #expect(change.creation?.fields.contains { $0.id == "evidence" } == true)

        let request = try #require(change.requests.first)
        #expect(request.method == .post)
        #expect(request.path == "/v1/subscriptionPromotionalOffers")
        let attributes = try attributes(request)
        #expect(attributes["name"] as? String == "Come back")
        #expect(attributes["offerCode"] as? String == "come_back")
        #expect(attributes["offerMode"] as? String == "PAY_AS_YOU_GO")
        #expect(attributes["duration"] as? String == "ONE_MONTH")
        #expect(attributes["numberOfPeriods"] as? Int == 3)
        #expect(try PushPagedRead.relationshipID("subscription", of: data(request)) == "sub1")

        let write = try #require(SubscriptionOfferWrite(request))
        #expect(write.resource == .promotional)
        #expect(write.plan.usPrice == Decimal(string: "4.99"))
        #expect(write.plan.territoryIDs == ["USA", "BRA"])
        #expect(write.plan.territoryPrices == ["BRA": Decimal(string: "9.90")])
        #expect(write.identity == "come_back")
        // Read back as the sheet and the tools see it.
        #expect(PromotionalOfferChangeBuilder.offer(in: change)?.trimmedIdentifier == "come_back")
        #expect(PromotionalOfferChangeBuilder.offer(in: change)?.terms.territoryPrices == Self.paid.territoryPrices)
    }

    @Test func theRequestAppleGetsHasOneInlinePricePerTerritory() throws {
        let request = SubscriptionOfferWrite.create(
            .promotional, attributes: ["offerCode": "x"], plan: OfferPricesPlan(subscriptionID: "sub1", terms: Self.paid)
        )
        let write = try #require(SubscriptionOfferWrite(request))
        let sent = write.request(prices: [
            OfferPriceReader.Price(territoryID: "USA", pricePointID: "pUSA"), OfferPriceReader.Price(territoryID: "BRA", pricePointID: "pBRA"),
        ])
        let body = try #require(PushPagedRead.body(of: sent))
        #expect(body[OfferPricesPlan.metaKey] == nil)
        let prices = (((body["data"] as? [String: Any])?["relationships"] as? [String: Any])?["prices"] as? [String: Any])?["data"] as? [[String: Any]]
        #expect(prices?.compactMap { $0["id"] as? String } == ["${price1}", "${price2}"])
        #expect(prices?.first?["type"] as? String == "subscriptionPromotionalOfferPrices")
        let included = try #require(body["included"] as? [[String: Any]])
        #expect(included.count == 2)
        #expect(PushPagedRead.relationshipID("territory", of: included[1]) == "BRA")
        #expect(PushPagedRead.relationshipID("subscriptionPricePoint", of: included[1]) == "pBRA")

        // A free offer's prices name only the territory.
        let free = write.request(prices: [OfferPriceReader.Price(territoryID: "USA", pricePointID: nil)])
        let freeIncluded = try #require(PushPagedRead.body(of: free)?["included"] as? [[String: Any]])
        #expect(PushPagedRead.relationshipID("subscriptionPricePoint", of: freeIncluded[0]) == nil)
    }

    @Test func newPricesReplaceTheOffersAndRestoreTheOldOnes() throws {
        let existing = ExistingPromotionalOffer(
            id: "po1", name: "Come back", identifier: "come_back", mode: .payAsYouGo, duration: .oneMonth, numberOfPeriods: 3,
            prices: ExistingOfferPrices(territoryIDs: ["BRA", "USA"], usPrice: Decimal(string: "2.99"))
        )
        var terms = existing.terms
        terms.price = Decimal(string: "1.99")
        let change = PromotionalOfferChangeBuilder(app: Self.app).pricesChange(for: existing, terms: terms, subscription: Self.monthly)
        let request = try #require(change.requests.first)
        #expect(request.method == .patch)
        #expect(request.path == "/v1/subscriptionPromotionalOffers/po1")
        #expect(SubscriptionOfferWrite(request)?.plan.usPrice == Decimal(string: "1.99"))
        #expect(try SubscriptionOfferWrite(#require(change.restoreRequests.first))?.plan.usPrice == Decimal(string: "2.99"))
        #expect(change.conflictCheck?.expected == "2.99")
        #expect(change.conflictCheck?.path.hasPrefix("/v1/subscriptionPromotionalOffers/po1/prices") == true)
    }

    @Test func deletingAnOfferSendsADelete() {
        let existing = ExistingPromotionalOffer(id: "po1", name: "Come back", identifier: "come_back", mode: .freeTrial, duration: .oneWeek)
        let change = PromotionalOfferChangeBuilder(app: Self.app).deletion(of: existing, subscription: Self.monthly)
        #expect(change.requests == [PushRequest(method: .delete, path: "/v1/subscriptionPromotionalOffers/po1", body: nil)])
        #expect(PromotionalOfferChangeBuilder.isDeletion(change))
        #expect(PurchaseSetupQueue.isSetup(change))
    }

    // MARK: - Win-back offers

    @Test func aWinBackOfferIsCreatedWithItsEligibilityAndDates() throws {
        let settings = WinBackOfferSettings(
            eligibility: WinBackEligibility(paidMonths: 2, sinceLastSubscribed: 1...6, waitMonths: nil),
            startDate: Self.start, priority: .high, promotionIntent: .autoGeneratedAssets
        )
        let offer = NewWinBackOffer(
            referenceName: "We miss you", offerID: "we_miss_you", terms: OfferTerms(mode: .freeTrial, duration: .oneMonth), settings: settings
        )
        let change = WinBackOfferChangeBuilder(app: Self.app).change(for: offer, subscription: Self.monthly)
        #expect(WinBackOfferChangeBuilder.owns(change))
        #expect(SubscriptionOfferChanges.kind(of: change) == .winBack)
        let request = try #require(change.requests.first)
        #expect(request.path == "/v1/winBackOffers")
        let attributes = try attributes(request)
        #expect(attributes["referenceName"] as? String == "We miss you")
        #expect(attributes["offerId"] as? String == "we_miss_you")
        #expect(attributes["periodCount"] as? Int == 1)
        #expect(attributes["customerEligibilityPaidSubscriptionDurationInMonths"] as? Int == 2)
        let since = attributes["customerEligibilityTimeSinceLastSubscribedInMonths"] as? [String: Any]
        #expect(since?["minimum"] as? Int == 1)
        #expect(since?["maximum"] as? Int == 6)
        #expect(attributes["startDate"] as? String == "2026-12-01")
        #expect(attributes["priority"] as? String == "HIGH")
        #expect(attributes["promotionIntent"] as? String == "USE_AUTO_GENERATED_ASSETS")
        #expect(SubscriptionOfferWrite(request)?.plan.usPrice == nil)
        #expect(WinBackOfferChangeBuilder.offer(in: change)?.settings == settings)
    }

    @Test func newSettingsSendOnlyWhatChanged() throws {
        let old = WinBackOfferSettings(startDate: Self.start, endDate: nil, priority: .normal)
        let existing = ExistingWinBackOffer(
            id: "wb1", referenceName: "We miss you", offerID: "we_miss_you", mode: .freeTrial, duration: .oneMonth, settings: old
        )
        var new = old
        new.priority = .high
        new.endDate = NewIntroductoryOffer.day(from: "2027-01-31")
        let change = WinBackOfferChangeBuilder(app: Self.app).settingsChange(for: existing, settings: new, subscription: Self.monthly)
        let request = try #require(change.requests.first)
        #expect(request.method == .patch)
        #expect(request.path == "/v1/winBackOffers/wb1")
        let sent = try attributes(request)
        #expect(Set(sent.keys) == ["priority", "endDate"])
        #expect(sent["endDate"] as? String == "2027-01-31")
        let restored = try attributes(#require(change.restoreRequests.first))
        #expect(restored["priority"] as? String == "NORMAL")
        #expect(restored["endDate"] is NSNull)
        #expect(change.conflictCheck?.expected == "NORMAL")
        #expect(change.blockedReason == nil)
        #expect(WinBackOfferChangeBuilder.settings(in: change, over: old) == new)

        // The same settings are nothing to push.
        let same = WinBackOfferChangeBuilder(app: Self.app).settingsChange(for: existing, settings: old, subscription: Self.monthly)
        #expect(same.blockedReason == SubscriptionOfferProblem.nothingChanged.message)
    }

    /// Apple's Help: once it's live, only its priority changes.
    @Test func aLiveOfferOnlyChangesItsPriority() {
        let live = ExistingWinBackOffer(
            id: "wb1", referenceName: "We miss you", offerID: "we_miss_you", mode: .freeTrial, duration: .oneMonth,
            settings: WinBackOfferSettings(startDate: Self.start, endDate: NewIntroductoryOffer.day(from: "2027-01-31"))
        )
        let queue = ChangeQueue()
        let offers = SubscriptionOfferQueue(app: Self.app, queue: queue, today: NewIntroductoryOffer.day(from: "2026-12-10") ?? .now)
        var priority = live.settings
        priority.priority = .high
        #expect(offers.problems(forSettings: priority, of: live).isEmpty)
        #expect(offers.queueSettings(priority, for: live, subscription: Self.monthly, source: .you).blockedReason == nil)

        var ending = priority
        ending.endDate = NewIntroductoryOffer.day(from: "2027-02-28")
        #expect(offers.problems(forSettings: ending, of: live) == [.onlyPriorityChanges])
        #expect(offers.problems(forSettings: live.settings, of: live) == [.nothingChanged])
        // The day before it starts, everything still changes.
        let before = SubscriptionOfferQueue(app: Self.app, queue: queue, today: NewIntroductoryOffer.day(from: "2026-11-30") ?? .now)
        #expect(before.problems(forSettings: ending, of: live).isEmpty)
    }

    @Test func aWinBackOfferNeedsAnApprovedSubscription() {
        let offers = SubscriptionOfferQueue(app: Self.app, queue: ChangeQueue(), today: NewIntroductoryOffer.day(from: "2026-11-23") ?? .now)
        let offer = NewWinBackOffer(
            referenceName: "We miss you", offerID: "we_miss_you", terms: OfferTerms(mode: .freeTrial, duration: .oneMonth),
            settings: WinBackOfferSettings(startDate: Self.start)
        )
        let extras = PurchaseExtras(offersRead: true)
        for (state, isTaken) in [("APPROVED", true), ("DEVELOPER_ACTION_NEEDED", true), ("READY_TO_SUBMIT", false), ("WAITING_FOR_REVIEW", false)] {
            var subscription = Self.monthly
            subscription.stateCode = state
            #expect(offers.problems(for: offer, subscription: subscription, extras: extras).contains(.subscriptionNotApproved) == !isTaken, "\(state)")
        }
    }

    /// An offer ID belongs to the whole subscription group, a custom code to
    /// the whole app.
    @Test func otherProductsIdentifiersAndCodesAreTaken() {
        var neighbours = OfferNeighbours()
        neighbours.groupOfferIDs = ["we_miss_you"]
        neighbours.customCodes = ["PODCAST30"]
        let offers = SubscriptionOfferQueue(
            app: Self.app, queue: ChangeQueue(), neighbours: neighbours, today: NewIntroductoryOffer.day(from: "2026-11-23") ?? .now
        )
        let extras = PurchaseExtras(offersRead: true)
        let winBack = NewWinBackOffer(
            referenceName: "We miss you", offerID: "we_miss_you", terms: OfferTerms(mode: .freeTrial, duration: .oneMonth),
            settings: WinBackOfferSettings(startDate: Self.start)
        )
        #expect(offers.problems(for: winBack, subscription: Self.monthly, extras: extras)
            == [.identifierTaken(NewWinBackOffer.identifierLabel, value: "we_miss_you")])
        var code = NewOfferCode(name: "Podcast", terms: OfferTerms(mode: .freeTrial, duration: .oneMonth))
        code.customCode = NewCustomCode(code: "podcast30", numberOfCodes: 10)
        #expect(offers.problems(for: code, subscription: Self.monthly, extras: extras) == [.customCodeTaken("PODCAST30")])
    }

    /// Apple: "you can't limit an offer to specific countries or regions".
    @Test func aPromotionalOffersCountriesStay() {
        let offers = SubscriptionOfferQueue(app: Self.app, queue: ChangeQueue())
        let existing = ExistingPromotionalOffer(id: "p1", name: "Come back", identifier: "come_back", mode: .payAsYouGo, duration: .oneMonth)
        var terms = existing.terms
        terms.price = Decimal(string: "2.99")
        #expect(!offers.problems(forPrices: terms, of: existing, subscription: Self.monthly).contains(.promotionalOffersRunEverywhere))
        terms.territories = .chosen(["USA"])
        #expect(offers.problems(forPrices: terms, of: existing, subscription: Self.monthly).contains(.promotionalOffersRunEverywhere))
    }

    // MARK: - Offer codes

    @Test func anOfferCodeComesWithItsCodesMadeAfterIt() throws {
        var code = NewOfferCode(name: "Podcast listeners", terms: OfferTerms(mode: .freeTrial, duration: .threeMonths))
        code.eligibilities = [.expired, .new]
        code.offerEligibility = .replaceIntroOffers
        code.autoRenews = false
        code.customCode = NewCustomCode(code: "podcast30", numberOfCodes: 1000, expirationDate: NewIntroductoryOffer.day(from: "2026-12-31"))
        code.oneTimeCodes = NewOneTimeCodes(numberOfCodes: 500, expirationDate: NewIntroductoryOffer.day(from: "2027-01-31") ?? .now, environment: .sandbox)
        let change = OfferCodeChangeBuilder(app: Self.app).change(for: code, subscription: Self.monthly)
        #expect(OfferCodeChangeBuilder.owns(change))
        #expect(change.requests.map(\.path) == [
            "/v1/subscriptionOfferCodes", "/v1/subscriptionOfferCodeCustomCodes", "/v1/subscriptionOfferCodeOneTimeUseCodes",
        ])
        let attributes = try attributes(change.requests[0])
        #expect(attributes["name"] as? String == "Podcast listeners")
        #expect(attributes["customerEligibilities"] as? [String] == ["NEW", "EXPIRED"])
        #expect(attributes["offerEligibility"] as? String == "REPLACE_INTRO_OFFERS")
        #expect(attributes["autoRenewEnabled"] as? Bool == false)

        let custom = try data(change.requests[1])
        #expect((custom["attributes"] as? [String: Any])?["customCode"] as? String == "PODCAST30")
        #expect((custom["attributes"] as? [String: Any])?["expirationDate"] as? String == "2026-12-31")
        #expect(PushPagedRead.relationshipID("offerCode", of: custom) == "{createdID:subscriptionOfferCodes}")
        let batch = try data(change.requests[2])
        #expect((batch["attributes"] as? [String: Any])?["numberOfCodes"] as? Int == 500)
        #expect((batch["attributes"] as? [String: Any])?["environment"] as? String == "SANDBOX")
        #expect(PushPagedRead.relationshipID("offerCode", of: batch) == "{createdID:subscriptionOfferCodes}")

        let read = try #require(OfferCodeChangeBuilder.offerCode(in: change))
        #expect(read.customCode?.code == "PODCAST30")
        #expect(read.oneTimeCodes?.numberOfCodes == 500)
        #expect(OfferCodeChangeBuilder.customCodes(in: change).map(\.code) == ["PODCAST30"])
    }

    @Test func codesForAnOfferCodeItHasNameIt() throws {
        let code = ExistingOfferCode(id: "oc1", name: "Podcast", eligibilities: [.new], mode: .freeTrial, duration: .oneMonth)
        let builder = OfferCodeChangeBuilder(app: Self.app)
        let custom = builder.customCodeChange(NewCustomCode(code: "LUMEN", numberOfCodes: 10), for: code, subscription: Self.monthly)
        #expect(try PushPagedRead.relationshipID("offerCode", of: data(#require(custom.requests.first))) == "oc1")
        let batch = builder.oneTimeCodesChange(
            NewOneTimeCodes(numberOfCodes: 5, expirationDate: Self.start), for: code, subscription: Self.monthly
        )
        #expect(batch.requests.first?.path == "/v1/subscriptionOfferCodeOneTimeUseCodes")
        #expect(custom.id != batch.id)
        #expect(PurchaseSetupQueue.isSetup(custom))
    }

    /// The same code again adds redemptions or a later last day.
    @Test func moreOfACustomCodeIsAnotherCreate() {
        let has = ExistingCustomCode(id: "cc1", code: "LUMEN", numberOfCodes: 1000, expirationDate: "2027-01-31")
        let code = ExistingOfferCode(
            id: "oc1", name: "Podcast", eligibilities: [.new], mode: .freeTrial, duration: .oneMonth, customCodes: [has]
        )
        let queue = ChangeQueue()
        let offers = SubscriptionOfferQueue(app: Self.app, queue: queue, today: NewIntroductoryOffer.day(from: "2026-12-10") ?? .now)
        let extras = PurchaseExtras(offerCodes: [code], offersRead: true)
        let more = NewCustomCode(code: "lumen", numberOfCodes: 5000, expirationDate: NewIntroductoryOffer.day(from: "2027-01-31"))
        let change = offers.queue(more, for: code, subscription: Self.monthly, extras: extras, source: .you)
        #expect(change.blockedReason == nil)
        #expect(change.title == "Offer code “Podcast” · more of LUMEN")
        #expect(change.oldValue == has.summary)
        #expect(change.requests.map(\.path) == ["/v1/subscriptionOfferCodeCustomCodes"])

        let same = NewCustomCode(code: "LUMEN", numberOfCodes: 1000, expirationDate: NewIntroductoryOffer.day(from: "2027-01-31"))
        #expect(offers.problems(for: same, code: code, subscription: Self.monthly, extras: extras) == [.customCodeRepeated("LUMEN")])
        let first = NewCustomCode(code: "NEW", numberOfCodes: 10)
        #expect(offers.queue(first, for: code, subscription: Self.monthly, extras: extras, source: .you).title == "Offer code “Podcast” · custom code")
    }

    @Test func aChangeSaysWhatAppleMayRefuse() {
        var code = NewOfferCode(name: "Podcast", terms: OfferTerms(mode: .freeTrial, duration: .oneMonth))
        code.oneTimeCodes = NewOneTimeCodes(numberOfCodes: 50, expirationDate: NewIntroductoryOffer.day(from: "2027-01-31") ?? .now)
        let date = NewIntroductoryOffer.day(from: "2026-12-10") ?? .now
        let change = OfferCodeChangeBuilder(app: Self.app).change(for: code, subscription: Self.monthly, at: date)
        #expect(change.blockedReason == nil)
        #expect(change.creation?.fields.first { $0.id == "cautions" }?.newValue
            == "Apple’s Help says 500 to \(25000.formatted()) codes at a time. Apple may refuse this batch.")

        let has = ExistingOfferCode(id: "oc1", name: "Podcast", eligibilities: [.new], mode: .freeTrial, duration: .oneMonth)
        let custom = NewCustomCode(code: "LUMEN", numberOfCodes: 30000)
        let more = OfferCodeChangeBuilder(app: Self.app).customCodeChange(custom, for: has, subscription: Self.monthly, evidence: ["README.md:3"], at: date)
        #expect(more.groupNote == "Apple’s Help says up to \(25000.formatted()) redemptions at a time. Apple may refuse more. · README.md:3")
    }

    @Test func deactivatingTurnsActiveOffAfterCheckingItsOn() throws {
        let custom = ExistingCustomCode(id: "cc1", code: "LUMEN", numberOfCodes: 10)
        let code = ExistingOfferCode(
            id: "oc1", name: "Podcast", eligibilities: [.new], mode: .freeTrial, duration: .oneMonth, customCodes: [custom]
        )
        let builder = OfferCodeChangeBuilder(app: Self.app)
        let whole = builder.deactivation(of: .offerCode, in: code, subscription: Self.monthly)
        let request = try #require(whole.requests.first)
        #expect(request.method == .patch)
        #expect(request.path == "/v1/subscriptionOfferCodes/oc1")
        #expect(try attributes(request)["active"] as? Bool == false)
        #expect(whole.conflictCheck?.expected == "1")

        let one = builder.deactivation(of: .customCode(custom), in: code, subscription: Self.monthly)
        #expect(one.requests.first?.path == "/v1/subscriptionOfferCodeCustomCodes/cc1")
        #expect(try data(#require(one.requests.first))["type"] as? String == "subscriptionOfferCodeCustomCodes")
        #expect(one.id != whole.id)
    }

    // MARK: - Queue

    @Test func theQueueRefusesTakenIdentifiersAcrossReviewAndPush() {
        let queue = ChangeQueue()
        let offers = SubscriptionOfferQueue(app: Self.app, queue: queue)
        let extras = PurchaseExtras(offersRead: true)
        let first = NewPromotionalOffer(name: "Come back", identifier: "come_back", terms: OfferTerms(mode: .freeTrial, duration: .oneWeek))
        offers.queue(first, for: Self.monthly, extras: extras, source: .you)
        #expect(offers.queued(for: Self.monthly).count == 1)
        // Its own change doesn't count against it; another with the same
        // identifier from a different name would replace it, so a second
        // identifier is free.
        #expect(offers.problems(for: first, subscription: Self.monthly, extras: extras).isEmpty)

        var code = NewOfferCode(name: "Podcast", terms: OfferTerms(mode: .freeTrial, duration: .oneMonth))
        code.customCode = NewCustomCode(code: "LUMEN", numberOfCodes: 10)
        offers.queue(code, for: Self.monthly, extras: extras, source: .you)
        var other = NewOfferCode(name: "Newsletter", terms: OfferTerms(mode: .freeTrial, duration: .oneMonth))
        other.customCode = NewCustomCode(code: "lumen", numberOfCodes: 10)
        #expect(offers.problems(for: other, subscription: Self.monthly, extras: extras).contains(.customCodeTaken("LUMEN")))

        #expect(offers.othersChange(id: first.changeID(in: Self.app, subscription: Self.monthly), source: .assistant(client: "Claude Code")) != nil)
        #expect(offers.othersChange(id: first.changeID(in: Self.app, subscription: Self.monthly), source: .you) == nil)
    }
}

private extension NewPromotionalOffer {
    func changeID(in app: StoreApp, subscription: PricingProduct) -> PendingChange.ID {
        PromotionalOfferChangeBuilder.changeID(appID: app.id, productID: subscription.productID, identifier: trimmedIdentifier)
    }
}
