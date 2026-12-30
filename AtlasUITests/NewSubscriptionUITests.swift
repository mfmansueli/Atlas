//
//  NewSubscriptionUITests.swift
//  AtlasUITests
//

import XCTest

/// Create Subscription from Pricing's empty state, in the DEBUG scene
/// `pricing-nosubs` (Quiet Timer sells nothing; nothing leaves the Mac).
@MainActor
final class NewSubscriptionUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testCreatingASubscriptionQueuesItForReview() {
        app.launch(debugScene: "pricing-nosubs")
        let create = app.buttons["pricing.addSubscription"]
        XCTAssertTrue(create.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["pricing.newSubscription.ask"].exists)
        let before = reviewCount()
        create.click()

        XCTAssertTrue(element("pricing.newSubscription").waitForExistence(timeout: 5))
        XCTAssertEqual(text(of: app.textFields["pricing.newSubscription.productID"]), "dev.northpier.quiet.premium.monthly")

        // Add without a description or price: both are named, nothing is
        // queued, and the cursor goes to the first, scrolled into view
        // below the sheet's fold.
        let add = app.buttons["pricing.newSubscription.add"]
        add.click()
        XCTAssertTrue(element("pricing.newSubscription.description.problem").waitForExistence(timeout: 5))
        XCTAssertTrue(element("pricing.newSubscription.price.problem").exists)
        let description = app.textFields["pricing.newSubscription.description"]
        XCTAssertTrue(waitForFocus(on: description))
        description.typeText("Every sound and timer")

        // Then the price, the one problem left.
        add.click()
        let price = app.textFields["pricing.newSubscription.price"]
        XCTAssertTrue(waitForFocus(on: price))
        price.typeText("2.99")
        add.click()

        XCTAssertTrue(element("pricing.newSubscription").waitForNonExistence(timeout: 5))
        let row = element("pricing.newSubscriptions.subscriptionSetup.0450000006.dev.northpier.quiet.premium.monthly")
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertEqual(reviewCount(), before + 1)

        // Pushed from the toolbar: the only Review & Push (board 57).
        app.buttons["workspace.reviewPushButton"].click()
        XCTAssertTrue(element("review.sheet").waitForExistence(timeout: 10))
        XCTAssertTrue(element("review.creation.subscriptionSetup.0450000006.dev.northpier.quiet.premium.monthly").waitForExistence(timeout: 5))
    }

    /// Nothing for sale yet (board 74): Add Subscription… at the top, no
    /// Prices | Retention, and the empty state's two buttons side by side
    /// with their whole titles (cut to the actions' width they were about
    /// 110–118 pt wide each).
    func testEmptyStateButtonsShowTheirWholeTitles() {
        app.launch(debugScene: "pricing-nosubs")
        let create = app.buttons["pricing.addSubscription"]
        XCTAssertTrue(create.waitForExistence(timeout: 10))
        XCTAssertFalse(element("pricing.page").exists)
        let buttons = [app.buttons["pricing.newSubscription.ask"], app.buttons["pricing.createInAppPurchase"]]
        let frames = buttons.map(\.frame)
        for (button, frame) in zip(buttons, frames) {
            XCTAssertGreaterThanOrEqual(frame.width, 140, "\(button.identifier) looks cut off")
        }
        XCTAssertLessThanOrEqual(frames[0].maxX, frames[1].minX)
        XCTAssertEqual(frames[0].midY, frames[1].midY, accuracy: 1)
        XCTAssertLessThan(create.frame.maxY, frames[0].minY)
    }

    /// Whether `element` gets the keyboard focus within a few seconds.
    /// The other countries' prices: recommended by default (Pro in the
    /// UI test host), with how many are lower and the table on demand;
    /// Review Later and Apple's automatic prices beside it.
    func testThePriceChoicesShowTheRecommendedPrices() {
        app.launch(debugScene: "pricing-nosubs")
        let create = app.buttons["pricing.addSubscription"]
        XCTAssertTrue(create.waitForExistence(timeout: 10))
        create.click()
        XCTAssertTrue(element("pricing.newSubscription").waitForExistence(timeout: 5))
        let price = app.textFields["pricing.newSubscription.price"]
        price.click()
        price.typeText("9.99")

        let recommended = element("pricing.newSubscription.prices.recommended")
        XCTAssertTrue(recommended.waitForExistence(timeout: 5))
        XCTAssertTrue(element("pricing.newSubscription.prices.review_later").exists)
        XCTAssertTrue(element("pricing.newSubscription.prices.equalized").exists)
        let summary = element("pricing.newSubscription.prices.summary")
        XCTAssertTrue(summary.waitForExistence(timeout: 5))
        XCTAssertTrue(text(of: summary).contains("lower than Apple’s automatic price"))
        element("pricing.newSubscription.prices.showCountries").bringIntoView(in: app)
        element("pricing.newSubscription.prices.showCountries").click()
        XCTAssertTrue(element("pricing.recommendedPrices.table").waitForExistence(timeout: 5))

        element("pricing.newSubscription.prices.equalized").click()
        XCTAssertTrue(summary.waitForNonExistence(timeout: 5))
    }

    /// Review… for the recommendations left for later: every country
    /// selected, the filter, and Apply Selected counting them.
    func testReviewingTheRecommendationsLater() {
        app.launch(debugScene: "newsub-review-later")
        let review = element("pricing.recommendedPrices.review")
        XCTAssertTrue(review.waitForExistence(timeout: 15))
        let apply = app.buttons["pricing.recommendedPrices.applySelected"]
        XCTAssertTrue(apply.isEnabled)
        let all = app.buttons["pricing.recommendedPrices.applyAll"].label
        XCTAssertTrue(apply.label.contains(all.replacingOccurrences(of: "Apply All ", with: "")))
        // The first rows only: the list makes the rest as it scrolls.
        app.checkBoxes["pricing.recommendedPrices.BRA"].click()
        XCTAssertFalse(apply.label == all.replacingOccurrences(of: "Apply All", with: "Apply Selected"))
        app.checkBoxes["pricing.recommendedPrices.muchLower"].click()
        XCTAssertTrue(app.buttons["pricing.recommendedPrices.keep"].exists)
        XCTAssertTrue(app.buttons["pricing.recommendedPrices.later"].exists)
    }

    private func waitForFocus(on element: XCUIElement) -> Bool {
        let focused = NSPredicate(format: "hasKeyboardFocus == true")
        return XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: focused, object: element)], timeout: 5) == .completed
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    /// A text element's string: its value on macOS, else its label.
    private func text(of element: XCUIElement) -> String {
        if let value = element.value as? String, !value.isEmpty { return value }
        return element.label
    }

    /// The number on Review & Push, from "N changes ready" (0 when Up to date).
    private func reviewCount() -> Int {
        let value = app.buttons["workspace.reviewPushButton"].value as? String ?? ""
        return Int(value.prefix { $0.isNumber }) ?? 0
    }
}
