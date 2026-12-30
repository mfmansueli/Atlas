//
//  AutopilotWebArtworkUITests.swift
//  AtlasUITests
//

import XCTest

/// The header and search Claude designed as HTML pages: Choose shows
/// each direction's own (three different images, not one layout
/// recolored), and full size a loop plays
/// live from the page's CSS, pauses, and follows the scrubber. Each test
/// attaches the window's screenshot.
@MainActor
final class AutopilotWebArtworkUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testChooseShowsEachDirectionsOwnPages() {
        app.launch(debugScene: "st-choose-web-artwork")
        // Guided Choose: each look shows its screenshots, then the header
        // and search pages Claude made for it.
        XCTAssertTrue(element("autopilot.guided.choose").waitForExistence(timeout: 20))

        let headers = app.descendants(matching: .any).matching(identifier: "autopilot.direction.extra.0")
        XCTAssertTrue(headers.element(boundBy: 2).waitForExistence(timeout: 10), "Three directions, each with its header")
        // Rendered by WebKit one by one: wait until the three differ.
        XCTAssertTrue(waitUntil(timeout: 30) {
            let images = (0..<3).map { headers.element(boundBy: $0).screenshot().pngRepresentation }
            return Set(images).count == 3
        }, "Each direction's header is its own page")
        let searches = app.descendants(matching: .any).matching(identifier: "autopilot.direction.extra.1")
        XCTAssertTrue(waitUntil(timeout: 30) {
            Set((0..<3).map { searches.element(boundBy: $0).screenshot().pngRepresentation }).count == 3
        }, "And its search image")
        attachScreenshot("Choose · Claude's own header and search")
    }

    func testAPagesLoopPlaysLiveAndPauses() {
        app.launch(debugScene: "st-lb-web-loop")
        XCTAssertTrue(element("studio.viewer").waitForExistence(timeout: 20))
        // The player's container merges into the viewer's (the outer
        // identifier wins), so it's found by its Play or Pause button and
        // watched through the viewer, where nothing else moves.
        let play = app.buttons["artwork.loop.play"]
        XCTAssertTrue(play.waitForExistence(timeout: 20), "The header's loop plays in the viewer")
        XCTAssertEqual(play.label, "Pause the loop")
        // The stars twinkle and the moon glows: the frames change. Only the
        // image is compared: the time under it moves too.
        RunLoop.current.run(until: .now.addingTimeInterval(2))
        let first = image(above: play)
        XCTAssertTrue(waitUntil(timeout: 5) { self.changed(self.image(above: play), from: first) }, "The page's CSS motion plays")
        attachScreenshot("Viewer · Claude's header loop playing")

        play.click()
        XCTAssertTrue(waitUntil { play.label == "Play the loop" })
        RunLoop.current.run(until: .now.addingTimeInterval(0.5))
        let paused = image(above: play)
        RunLoop.current.run(until: .now.addingTimeInterval(1.5))
        XCTAssertFalse(changed(image(above: play), from: paused), "Paused, it stays put")

        // Dragged elsewhere, the page shows that moment, and stays paused.
        let time = element("artwork.loop.time")
        element("artwork.loop.scrubber").coordinate(withNormalizedOffset: CGVector(dx: 0.52, dy: 0.5)).click()
        XCTAssertTrue(waitUntil { self.text(of: time).hasPrefix("0:10") }, text(of: time))
        XCTAssertTrue(waitUntil(timeout: 5) { self.changed(self.image(above: play), from: paused) }, "The page seeks with the scrubber")
        XCTAssertEqual(play.label, "Play the loop")
        attachScreenshot("Viewer · Claude's header loop moved to 0:10")
    }

    /// The viewer's screenshot above `controls`: the image alone.
    private func image(above controls: XCUIElement) -> Data {
        let viewer = element("studio.viewer")
        let shot = viewer.screenshot().image
        guard let image = shot.cgImage(forProposedRect: nil, context: nil, hints: nil), viewer.frame.width > 0 else { return Data() }
        let scale = CGFloat(image.width) / viewer.frame.width
        let height = max(1, (controls.frame.minY - viewer.frame.minY - 14) * scale)
        guard let cropped = image.cropping(to: CGRect(x: 0, y: 0, width: CGFloat(image.width), height: height)) else { return Data() }
        return NSBitmapImageRep(cgImage: cropped).representation(using: .png, properties: [:]) ?? Data()
    }

    /// Whether more than a few pixels changed enough to be seen: two shots
    /// of a page at rest can differ by a shade nobody sees.
    private func changed(_ image: Data, from other: Data) -> Bool {
        guard let new = NSBitmapImageRep(data: image), let old = NSBitmapImageRep(data: other),
              let newPixels = new.bitmapData, let oldPixels = old.bitmapData,
              new.bytesPerPlane == old.bytesPerPlane else { return true }
        var seen = 0
        for index in 0..<new.bytesPerPlane where abs(Int(newPixels[index]) - Int(oldPixels[index])) > 6 {
            seen += 1
            if seen > 20 { return true }
        }
        return false
    }

    // MARK: - Helpers

    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func waitUntil(timeout: TimeInterval = 5, _ condition: () -> Bool) -> Bool {
        let deadline = Date.now.addingTimeInterval(timeout)
        while Date.now < deadline {
            if condition() { return true }
            RunLoop.current.run(until: .now.addingTimeInterval(0.3))
        }
        return condition()
    }

    private func text(of element: XCUIElement) -> String {
        (element.value as? String).flatMap { $0.isEmpty ? nil : $0 } ?? element.label
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }
}
