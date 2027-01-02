//
//  RefreshScopeTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What reads again after a push: the sections that show what it changed.
@Suite("Refresh · what it reads")
struct RefreshScopeTests {
    private func sections(after changed: Set<AppWorkspaceSection>) -> Set<AppWorkspaceSection> {
        let scope = RefreshScope.pushed(["lumen": changed])
        return Set(AppWorkspaceSection.allCases.filter { scope.includes($0, of: "lumen") })
    }

    @Test func refreshReadsEverything() {
        for section in AppWorkspaceSection.allCases {
            #expect(RefreshScope.everything.includes(section, of: "lumen"))
            #expect(RefreshScope.everything.readsOnScreen(section, of: nil))
        }
        #expect(RefreshScope.everything.includesAppNames)
    }

    /// Every section shows what it writes.
    @Test(arguments: AppWorkspaceSection.allCases)
    func aSectionReadsItsOwnChange(section: AppWorkspaceSection) {
        #expect(sections(after: [section]).contains(section))
    }

    @Test func aPriceLeavesTheListingsSectionsAlone() {
        #expect(sections(after: [.subscriptionPricing]) == [.subscriptionPricing, .storePage, .analytics])
    }

    @Test func aTextReadsEverythingThatShowsTexts() {
        #expect(sections(after: [.storePage]).isDisjoint(with: [.subscriptionPricing, .reviews, .inAppEvents]))
        #expect(sections(after: [.storePage]).isSuperset(of: [.overview, .screenshots, .productPages, .appInformation]))
    }

    /// Who shows another section's data is told of its pushes.
    @Test func whoShowsAnothersDataReadsAgain() {
        #expect(sections(after: [.screenshots]).isSuperset(of: [.overview, .productPages]))
        #expect(sections(after: [.appInformation]).contains(.storePage), "the privacy policy's URL")
        #expect(sections(after: [.inAppEvents]) == [.inAppEvents, .nominations])
        #expect(sections(after: [.reviews]) == [.reviews])
    }

    @Test func anotherAppKeepsEverything() {
        let scope = RefreshScope.pushed(["lumen": [.storePage]])
        for section in AppWorkspaceSection.allCases {
            #expect(!scope.includes(section, of: "habitat"))
            #expect(!scope.includes(section, of: nil))
        }
    }

    @Test func aVersionsNewStateReadsAllButTheReviews() {
        let scope = RefreshScope.version(of: "lumen")
        #expect(AppWorkspaceSection.allCases.filter { !scope.includes($0, of: "lumen") } == [.reviews])
    }

    /// No push changes Apple's reports: open, Analytics stays; opened
    /// again, it reads what it shows of the other sections.
    @Test func analyticsDoesntAskForItsReportsAfterAPush() {
        let scope = RefreshScope.pushed(["lumen": [.storePage]])
        #expect(scope.includes(.analytics, of: "lumen"))
        #expect(!scope.readsOnScreen(.analytics, of: "lumen"))
        #expect(scope.readsOnScreen(.storePage, of: "lumen"))
    }

    @Test func theAppListIsReadOnlyWhenANameMayHaveChanged() {
        #expect(RefreshScope.pushed(["lumen": [.storePage]]).includesAppNames)
        #expect(!RefreshScope.pushed(["lumen": [.inAppEvents]]).includesAppNames)
    }

    @Test func addingEverythingIsEverything() {
        let pushed = RefreshScope.pushed(["lumen": [.reviews]])
        #expect(pushed.adding(.everything) == .everything)
        #expect(RefreshScope.everything.adding(pushed) == .everything)
        #expect(pushed.adding(.pushed(["lumen": [.nominations]])) == .sections(["lumen": [.reviews, .nominations]]))
    }
}
