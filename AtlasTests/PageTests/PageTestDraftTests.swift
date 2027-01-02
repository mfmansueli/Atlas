//
//  PageTestDraftTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The test being prepared on this Mac: its versions' sets, what's sent in
/// each language, and Save for Later.
@MainActor
@Suite("Page test · the draft")
struct PageTestDraftTests {
    private typealias Fixtures = PageTestFixtures

    private let folder = FileManager.default.temporaryDirectory.appending(path: "AtlasPageTestDrafts-\(UUID().uuidString)", directoryHint: .isDirectory)

    @Test func versionsAreNamedByTheirLetter() {
        let draft = Fixtures.draft()
        #expect(draft.versions.map(draft.title(of:)) == ["Version A", "Version B"])
        #expect(draft.takesAnother)
        #expect(PageTestDraft(versions: Array(repeating: PageTestVersionDraft(), count: 3)).takesAnother == false, "Apple takes three")
    }

    @Test func aSetReplacesTheOneInItsPlaceAndAnEmptyOneTakesItOut() {
        var version = PageTestVersionDraft()
        version.put(Fixtures.screenshots(files: ["1.png"]))
        version.put(Fixtures.screenshots(files: ["2.png", "3.png"]))
        version.put(Fixtures.screenshots("de-DE", files: ["4.png"]))
        #expect(version.sets.count == 2)
        #expect(version.files(.screenshots, on: .iPhone, in: "ja").map(\.fileName) == ["2.png", "3.png"], "Every language's, without its own")
        #expect(version.files(.screenshots, on: .iPhone, in: "de-DE").map(\.fileName) == ["4.png"])
        #expect(version.files(.screenshots, on: .iPad, in: "de-DE").isEmpty)
        version.put(Fixtures.screenshots("de-DE", files: []))
        #expect(version.files(.screenshots, on: .iPhone, in: "de-DE").map(\.fileName) == ["2.png", "3.png"])
    }

    @Test func eachLanguageGetsItsSetsIPhoneFirst() {
        let version = PageTestVersionDraft(sets: [Fixtures.screenshots(on: .iPad, files: ["pad.png"]), Fixtures.screenshots("de-DE", files: ["de.png"])])
        let uploads = version.uploads(in: ["en-US", "de-DE"])
        #expect(uploads.map(\.locale) == ["en-US", "de-DE", "de-DE"])
        #expect(uploads.map(\.displayType) == [.iPad, .iPhone, .iPad])
        #expect(uploads.map { $0.files.map(\.fileName) } == [["pad.png"], ["de.png"], ["pad.png"]])
    }

    // MARK: - Save for Later

    @Test func aSavedTestSurvivesARelaunchAndAChangeThatWasntDoesnt() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let draft = Fixtures.draft()
        try PageTestDraftStore(folder: folder).save(draft, for: "lumen")

        let relaunched = PageTestDraftStore(folder: folder)
        #expect(relaunched.draft(for: "lumen") == draft)
        #expect(relaunched.draft(for: "alba").isEmpty, "Each app has its own")

        var changed = draft
        changed.trafficProportion = 75
        relaunched.keep(changed, for: "lumen")
        #expect(relaunched.draft(for: "lumen").trafficProportion == 75)
        #expect(PageTestDraftStore(folder: folder).draft(for: "lumen").trafficProportion == 50)
    }

    @Test func clearingLeavesNothingAndKeepsTheTestThePersonClosed() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = PageTestDraftStore(folder: folder)
        try store.save(Fixtures.draft(), for: "lumen")
        store.close(testID: "exp-1", for: "lumen")
        store.clear(for: "lumen")
        let relaunched = PageTestDraftStore(folder: folder).kept(for: "lumen")
        #expect(relaunched.draft == nil)
        #expect(relaunched.closedTestID == "exp-1")
    }

    @Test func itKnowsTheFilesItNeedsSavedOrNot() throws {
        let store = PageTestDraftStore()
        try store.save(PageTestDraft(versions: [PageTestVersionDraft(sets: [Fixtures.screenshots(files: ["1.png"])])]), for: "lumen")
        store.keep(PageTestDraft(versions: [PageTestVersionDraft(icon: PageTestIcon(name: "New", filePath: "/tmp/icon.png"))]), for: "lumen")
        #expect(store.filePaths(for: "lumen") == ["/tmp/page-test/1.png", "/tmp/icon.png"])
    }
}
