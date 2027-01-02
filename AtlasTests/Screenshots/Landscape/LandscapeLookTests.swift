//
//  LandscapeLookTests.swift
//  Atlas
//

import Testing
@testable import Atlas

/// The three looks Make Screenshots offers a Mac or Apple Vision Pro app.
@Suite("Landscape looks")
struct LandscapeLookTests {
    private func looks(
        _ current: TemplateStarter?, hasTemplate: Bool = true, picked: TemplateStarter? = nil, on display: ScreenshotDisplayType = .mac
    ) -> [LandscapeLook] {
        LandscapeLook.looks(hasTemplate: hasTemplate, current: current, picked: picked, on: display)
    }

    @Test func theSetsLookThenTwoThatDiffer() {
        #expect(looks(.above) == [.current(.above), .starter(.boldStack), .starter(.cinema)])
        #expect(looks(.above, on: .visionPro) == [.current(.above), .starter(.boldStack), .starter(.spotlight)])
    }

    @Test func theSetsLookIsntOfferedTwice() {
        let looks = looks(.boldStack)
        #expect(looks.count == 3)
        #expect(Set(looks.compactMap(\.starter)).count == 3)
        #expect(looks[1] == .starter(.cinema))
    }

    @Test func withoutATemplateItStartsWithCaptionAbove() {
        #expect(looks(nil, hasTemplate: false).first == .starter(.above))
    }

    @Test func aDesignOfItsOwnHasItsOwnName() {
        let first = looks(nil)[0]
        #expect(first == .current(nil))
        #expect(first.title == "Your design")
        #expect(first.line(on: .mac) == "The look you have now")
    }

    @Test func oneFromAllTheTemplatesTakesTheThirdPlace() {
        #expect(looks(.above, picked: .poster) == [.current(.above), .starter(.boldStack), .starter(.poster)])
        #expect(looks(.above, picked: .cinema) == looks(.above))
        #expect(looks(.above, picked: .above) == looks(.above))
    }
}
