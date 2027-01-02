//
//  PageTestModelTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The page in Screenshots: its cards and what VoiceOver says of them, the
/// toolbar's line, and what each button does. App Store Connect is a fake.
@MainActor
@Suite("Page test · the page")
struct PageTestModelTests {
    private typealias Fixtures = PageTestFixtures

    private func model(
        _ test: PageTestAtApple? = nil, draft: PageTestDraft? = nil, suggestion: PageTestSuggestion? = nil, fake: FakePageTestRequests? = nil
    ) async -> PageTestModel {
        let services = FakePageTestServices(Fixtures.snapshot(test), fake: fake)
        if let draft { services.drafts.keep(draft, for: Fixtures.app.id) }
        let suggestions = PageTestSuggestionStore()
        if let suggestion { suggestions.put(suggestion, for: Fixtures.app.id) }
        let model = PageTestModel(app: Fixtures.app, services: services, suggestions: suggestions)
        await model.load()
        return model
    }

    private func suggestion(_ action: PageTestSuggestion.Action) -> PageTestSuggestion {
        PageTestSuggestion(id: "pts-1", action: action, client: "Claude Code", why: "Warm covers get more taps in your events.")
    }

    // MARK: - Cards

    @Test func thePageNowComesFirstThenEachVersionWithItsShare() async {
        let model = await model(draft: Fixtures.draft())
        #expect(model.cards.map(\.title) == ["Your page now", "Version A", "Version B"])
        #expect(model.cards.map(\.share) == [50, 25, 25])
        #expect(model.cards.map(\.caption) == ["People who aren’t in the test see it too.", "New screenshots", "New screenshots and icon"])
        #expect(model.cards[2].spoken == "Version B, 25 percent of people, new screenshots and icon")
        #expect(model.cards[0].spoken == "Your page now, 50 percent of people")
        #expect(model.footer == "Apple reviews the versions first. Only people on iPhone and iPad see them.")
    }

    @Test func aVersionWithAnIconTheAppDoesntHaveCantStart() async {
        let model = await model(draft: Fixtures.draft(icon: "AppIcon-Sunrise"))
        #expect(model.cards[2].spoken == "Version B can’t start. This icon isn’t in build 204, the one on the App Store.")
        #expect(model.footer == "Version B can’t start with an icon that isn’t in the app.")
        let request = model.addIconRequest(for: model.draft.versions[1])
        #expect(request?.title == "Add the icon AppIcon-Sunrise")

        model.useOwnIcon(in: model.draft.versions[1])
        #expect(model.problems.isEmpty)
        #expect(model.cards[2].caption == "New screenshots")
    }

    @Test func aRunningTestShowsItsVersionsAndNoResult() async {
        let model = await model(Fixtures.running())
        #expect(model.title == "Warm colors")
        #expect(model.dayText == "Day 12")
        #expect(model.status == "Page test · running, day 12")
        #expect(model.cards.map(\.id) == ["page", "tr-1", "tr-2"])
        #expect(model.cards[2].spoken == "Version B, 25 percent of people, new screenshots and icon")
    }

    // MARK: - Words

    @Test func thePeopleAreSaidInWords() async {
        let model = await model(draft: Fixtures.draft())
        #expect(model.status == "Page test · not started")
        #expect(model.peopleText == "Half of the people who open the page, in all 3 languages")
        model.draft.trafficProportion = 75
        #expect(model.peopleText == "75% of the people who open the page, in all 3 languages")
    }

    @Test func aUsedVersionSaysSoAndLeavesTheIcon() async throws {
        let model = await model(Fixtures.used())
        #expect(model.subtitle == "You chose Version B. Its screenshots are on your page.")
        #expect(model.status == "Page test · ended today")
        guard case let .used(test, version) = model.stage else {
            Issue.record("\(model.stage) isn't a used version")
            return
        }
        #expect(try #require(model.makeDefaultIconRequest(for: version, in: test)).title == "Make AppIcon-Warm the app’s icon")
        model.startAnother()
        #expect(model.stage == .preparing)
    }

    @Test func theSheetSaysWhatChanges() {
        var version = Fixtures.running().versions[1]
        #expect(PageTestModel.mediaText(version) == "5 screenshots")
        version.previewSets = [LiveAppPreviewSet(id: "p", locale: "en-US", displayType: .iPhone, previewCount: 1)]
        #expect(PageTestModel.mediaText(version) == "5 screenshots and 1 App Preview")
        #expect(PageTestModel.useText(version) == "Everyone sees its screenshots from now on. You can’t undo this.")
        version.screenshotSets = []
        #expect(PageTestModel.useText(version) == "Everyone sees its App Previews from now on. You can’t undo this.")
    }

    // MARK: - Buttons

    @Test func removingAVersionCanBeUndone() async {
        let draft = Fixtures.draft()
        let model = await model(draft: draft)
        model.remove(draft.versions[0])
        #expect(model.toast?.text == "Version A removed.")
        #expect(model.cards.map(\.title) == ["Your page now", "Version A"], "Version B takes its letter")
        model.undo()
        #expect(model.draft == draft)
    }

    @Test func submittingMakesTheTestAndOpensTheSubmission() async throws {
        let draft = PageTestDraft(versions: [PageTestVersionDraft(icon: PageTestIcon(name: "AppIcon-Warm"))])
        let fake = FakePageTestRequests()
        let model = await model(draft: draft, fake: fake)
        model.submit(named: "  Warm icon ")
        for _ in 0..<500 where model.submits == nil {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(model.submits == "exp-new")
        #expect(fake.log.contains("create Warm icon 50"))
        #expect(model.draft.isEmpty, "The draft is at Apple now")
        #expect(model.stage.test?.experiment.id == "exp-new")
    }

    @Test func stoppingEndsTheTest() async {
        let fake = FakePageTestRequests(tests: [Fixtures.running().experiment])
        let model = await model(Fixtures.running(), fake: fake)
        await model.confirm(.stop)
        #expect(fake.log == ["stop exp-1"])
        #expect(model.stage == .preparing)
        #expect(model.toast?.text == "Test stopped. Everyone sees your page now.")
    }

    @Test func aStopAppleRefusedLeavesItRunning() async {
        let fake = FakePageTestRequests(tests: [Fixtures.running().experiment], failures: ["stop": .server(statusCode: 500, detail: nil)])
        let model = await model(Fixtures.running(), fake: fake)
        await model.confirm(.stop)
        #expect(model.failure?.summary.hasPrefix("The test didn’t stop.") == true)
        #expect(model.stage.test?.isRunning == true)
    }

    @Test(arguments: [(true, ["promote tr-2 live", "promote tr-2 next"]), (false, ["promote tr-2 live"])])
    func usingAVersionAsksForTheOnesChecked(andNext: Bool, calls: [String]) async {
        let fake = FakePageTestRequests(tests: [Fixtures.running().experiment])
        let model = await model(Fixtures.running(), fake: fake)
        await model.use(Fixtures.running().versions[1], in: Fixtures.running(), andNext: andNext)
        #expect(fake.log == calls)
        #expect(model.sheet == nil)
    }

    // MARK: - Suggestions

    @Test func suggestedVersionsReplaceTheDraftWithUndo() async {
        let before = PageTestDraft(name: "Mine", versions: [PageTestVersionDraft(icon: PageTestIcon(name: "AppIcon-Night"))])
        let model = await model(draft: before, suggestion: suggestion(.prepare(Fixtures.draft())))
        #expect(model.suggestion?.title == "Claude Code suggests a page test with 2 versions")
        model.takeSuggestion()
        #expect(model.draft.versions.count == 2)
        #expect(model.suggestion == nil)
        model.undo()
        #expect(model.draft == before)
    }

    @Test func aSuggestionToUseAVersionStillAsks() async {
        let fake = FakePageTestRequests(tests: [Fixtures.running().experiment])
        let action = PageTestSuggestion.Action.use(testID: "exp-1", versionID: "tr-2", title: "Version B")
        let model = await model(Fixtures.running(), suggestion: suggestion(action), fake: fake)
        model.takeSuggestion()
        #expect(model.sheet == .use("tr-2"))
        #expect(fake.log.isEmpty)
    }

    @Test func aSuggestionAboutAnotherTestDoesntShow() async {
        let model = await model(Fixtures.running(), suggestion: suggestion(.stop(testID: "exp-old")))
        #expect(model.suggestion == nil)
    }
}
