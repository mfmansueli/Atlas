//
//  PageTestReadinessTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// What keeps a test from being submitted, said on the version's card and
/// beside Submit the Test….
@Suite("Page test · readiness")
struct PageTestReadinessTests {
    private typealias Fixtures = PageTestFixtures

    @Test func aTestWithNewThingsInEachVersionIsReady() {
        #expect(PageTestReadiness.problems(Fixtures.draft(), in: Fixtures.snapshot()).isEmpty)
    }

    @Test func anIconThatIsntInTheBuildStopsItsVersion() throws {
        let draft = Fixtures.draft(icon: "AppIcon-Sunrise")
        let problems = PageTestReadiness.problems(draft, in: Fixtures.snapshot())
        let problem = try #require(problems.first)
        #expect(problems.count == 1)
        #expect(problem.versionID == draft.versions[1].id)
        #expect(problem.cardText == "This icon isn’t in build 204, the one on the App Store.")
        #expect(problem.footer == "Version B can’t start with an icon that isn’t in the app.")
    }

    @Test func withoutABuildNumberItSaysTheAppOnTheAppStore() throws {
        var snapshot = Fixtures.snapshot()
        snapshot.buildNumber = nil
        let problem = try #require(PageTestReadiness.problems(Fixtures.draft(icon: "AppIcon-Sunrise"), in: snapshot).first)
        #expect(problem.cardText == "This icon isn’t in the app on the App Store.")
    }

    @Test func aVersionNeedsSomethingNew() throws {
        let draft = PageTestDraft(versions: [PageTestVersionDraft()])
        let problem = try #require(PageTestReadiness.problems(draft, in: Fixtures.snapshot()).first)
        #expect(problem == .nothingNew(version: draft.versions[0].id, title: "Version A"))
        #expect(problem.footer == "Version A needs something new.")
    }

    @Test func aTestNeedsAPageOnTheAppStoreAndAVersion() {
        #expect(PageTestReadiness.problems(Fixtures.draft(), in: Fixtures.snapshot(live: nil)) == [.noLivePage])
        #expect(PageTestReadiness.problems(PageTestDraft(), in: Fixtures.snapshot()) == [.noVersions])
    }
}
