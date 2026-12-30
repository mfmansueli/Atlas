//
//  WaysToPayUITests.swift
//  AtlasUITests
//

import XCTest

/// Ways to Pay, a subscription's second tab in Pricing (board 112), on
/// Lumen's fixtures: paying monthly for 12 months and lower prices for
/// groups, from Set Up… to Review & Push.
@MainActor
final class WaysToPayUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id]
    }

    /// The card's Not pushed pill: a text's words are its value.
    private var notPushed: XCUIElement {
        // "Pay monthly, stay 12 months: Not pushed".
        app.staticTexts.matching(NSPredicate(format: "value ENDSWITH %@ OR label ENDSWITH %@", "Not pushed", "Not pushed")).firstMatch
    }

    private func open(_ scene: String, waitingFor id: String) {
        app.launch(debugScene: scene)
        XCTAssertTrue(element(id).waitForExistence(timeout: 15), "\(id) in \(scene)")
    }

    // MARK: - Setting up

    func testSettingUpMonthlyPaymentsWaitsAndUndoTakesItBack() {
        open("wp-off", waitingFor: "waysToPay.monthly.setUp")
        XCTAssertTrue(element("waysToPay.groups.setUp").exists)
        element("waysToPay.monthly.setUp").click()

        let add = element("waysToPay.monthly.add")
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        XCTAssertTrue(element("waysToPay.monthly.price").exists)
        // The one being set up has the page to itself.
        XCTAssertFalse(element("waysToPay.groups.setUp").exists)
        XCTAssertTrue(element("waysToPay.changeApp").exists)
        XCTAssertTrue(add.isEnabled)
        add.click()

        let edit = element("waysToPay.monthly.edit")
        XCTAssertTrue(edit.waitForExistence(timeout: 10))
        XCTAssertTrue(notPushed.exists)
        element("toast.undo").click()
        XCTAssertTrue(element("waysToPay.monthly.setUp").waitForExistence(timeout: 5))
    }

    func testCancelLeavesItOff() {
        open("wp-qty", waitingFor: "waysToPay.groups.cancel")
        element("waysToPay.groups.cancel").click()
        XCTAssertTrue(element("waysToPay.groups.setUp").waitForExistence(timeout: 5))
        XCTAssertTrue(element("waysToPay.monthly.setUp").exists)
    }

    func testAStepIsAddedAndRemoved() {
        open("wp-qty", waitingFor: "waysToPay.groups.addStep")
        XCTAssertTrue(element("waysToPay.groups.seats.3").exists)
        XCTAssertFalse(element("waysToPay.groups.seats.4").exists)
        element("waysToPay.groups.addStep").click()
        XCTAssertTrue(element("waysToPay.groups.seats.4").waitForExistence(timeout: 5))
        // Five with the first seat is Apple's most.
        XCTAssertTrue(element("waysToPay.groups.addStep").waitForNonExistence(timeout: 5))
        element("waysToPay.groups.remove.4").click()
        XCTAssertTrue(element("waysToPay.groups.seats.4").waitForNonExistence(timeout: 5))
        XCTAssertTrue(element("waysToPay.groups.locks").exists)
    }

    // MARK: - What Apple would refuse

    func testAPriceAppleRefusesSaysWhyAndCantBeAdded() {
        open("wp-month-low", waitingFor: "waysToPay.monthly.problem")
        XCTAssertFalse(element("waysToPay.monthly.add").isEnabled)
        app.terminate()

        open("wp-qty-bad", waitingFor: "waysToPay.groups.problem")
        XCTAssertFalse(element("waysToPay.groups.add").isEnabled)
    }

    /// The countries Apple leaves out are listed, off, with why.
    func testChoosingCountriesListsTheOnesAppleLeavesOut() {
        open("wp-ctry", waitingFor: "waysToPay.countries.done")
        XCTAssertTrue(element("waysToPay.countries.notOffered.USA").exists)
        XCTAssertFalse(element("waysToPay.countries.notOffered.USA").isEnabled)
        XCTAssertTrue(element("waysToPay.countries.notOffered.SGP").exists)
        element("waysToPay.countries.some").click()
        XCTAssertTrue(element("waysToPay.countries.notOffered").waitForExistence(timeout: 5))
        XCTAssertTrue(element("pricing.territories.search").exists)
        element("waysToPay.countries.everywhere").click()
        element("waysToPay.countries.done").click()
        XCTAssertTrue(element("waysToPay.countries.done").waitForNonExistence(timeout: 5))
        XCTAssertTrue(element("waysToPay.monthly.add").exists)
    }

    // MARK: - On the App Store

    func testStopOfferingAsksFirst() {
        open("wp-stop", waitingFor: "waysToPay.confirm.action")
        element("waysToPay.confirm.keep").click()
        XCTAssertTrue(element("waysToPay.confirm.action").waitForNonExistence(timeout: 5))
        element("waysToPay.monthly.stopOffering").click()
        XCTAssertTrue(element("waysToPay.confirm.action").waitForExistence(timeout: 5))
        element("waysToPay.confirm.action").click()
        XCTAssertTrue(element("waysToPay.monthly.undo").waitForExistence(timeout: 5))
        XCTAssertTrue(notPushed.exists)
    }

    /// Apple can't edit a scheduled price: it's canceled, after asking.
    func testCancelingAScheduledChangeAsksFirst() {
        open("wp-sched", waitingFor: "waysToPay.groups.cancelChange")
        XCTAssertFalse(element("waysToPay.groups.edit").exists)
        element("waysToPay.groups.cancelChange").click()
        XCTAssertTrue(element("waysToPay.confirm.action").waitForExistence(timeout: 5))
        element("waysToPay.confirm.action").click()
        XCTAssertTrue(element("waysToPay.groups.undo").waitForExistence(timeout: 5))
    }

    // MARK: - The assistant's ideas

    func testAcceptingAnIdeaPutsItInReviewAndPush() {
        open("wp-sug", waitingFor: "waysToPay.monthly.suggestion.accept")
        element("waysToPay.monthly.suggestion.accept").click()
        XCTAssertTrue(element("waysToPay.monthly.edit").waitForExistence(timeout: 10))
        XCTAssertFalse(element("waysToPay.monthly.suggestion.accept").exists)
    }

    func testDismissingAnIdeaCanBeUndone() {
        open("wp-qsug", waitingFor: "waysToPay.groups.suggestion.dismiss")
        element("waysToPay.groups.suggestion.dismiss").click()
        XCTAssertTrue(element("waysToPay.groups.suggestion.dismiss").waitForNonExistence(timeout: 5))
        element("toast.undo").click()
        XCTAssertTrue(element("waysToPay.groups.suggestion.dismiss").waitForExistence(timeout: 5))
    }

    // MARK: - Review & Push

    /// A price in 173 countries is one row with their number, and its
    /// countries open under it.
    func testManyCountriesAreOneRowThatOpens() {
        let row = "review.creation.waysToPay.6450100002.monthly"
        open("wp-rp", waitingFor: "\(row).open")
        XCTAssertTrue(element("\(row).count").exists)
        XCTAssertFalse(element("\(row).DEU").exists)
        element("\(row).open").click()
        XCTAssertTrue(element("\(row).DEU").waitForExistence(timeout: 5))
        element("\(row).open").click()
        XCTAssertTrue(element("\(row).DEU").waitForNonExistence(timeout: 5))
    }

    // MARK: - What can't be offered or read

    func testWhatCouldntBeReadDoesntLookOff() {
        open("wp-unread", waitingFor: "waysToPay.tryAgain")
        XCTAssertFalse(element("waysToPay.monthly.setUp").exists)
        XCTAssertFalse(element("waysToPay.groups.setUp").exists)
    }

    func testFamilySharingTurnsSeatsOff() {
        open("wp-family", waitingFor: "waysToPay.groups.seatsOff")
        XCTAssertFalse(element("waysToPay.groups.setUp").exists)
        XCTAssertTrue(element("waysToPay.monthly.setUp").exists)
    }

    /// Paying monthly for 12 months is a yearly subscription's.
    func testAMonthlySubscriptionOpensTheYearlyOne() {
        open("wp-1m", waitingFor: "waysToPay.openYearly")
        XCTAssertFalse(element("waysToPay.monthly.setUp").exists)
        element("waysToPay.openYearly").click()
        XCTAssertTrue(element("waysToPay.monthly.setUp").waitForExistence(timeout: 10))
    }

    /// 860 × 560: every control of the form can be reached.
    func testTheFormFitsTheSmallestWindow() {
        app.launchArguments = [
            "-AtlasDebugScene", "wp-month", "-AtlasDebugWindowSize", "860x560", "-ApplePersistenceIgnoreState", "YES",
        ]
        app.launch()
        XCTAssertTrue(element("waysToPay.monthly.price").waitForExistence(timeout: 15))
        let add = element("waysToPay.monthly.add")
        element("pricing.product.waysToPay").scroll(byDeltaX: 0, deltaY: -800)
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        XCTAssertTrue(add.isHittable)
    }
}
