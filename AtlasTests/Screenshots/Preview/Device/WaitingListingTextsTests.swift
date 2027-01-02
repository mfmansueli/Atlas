//
//  WaitingListingTextsTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// The texts Preview takes from Review & Push.
@Suite("Preview · texts that wait in Review & Push")
struct WaitingListingTextsTests {
    private let content = SampleStorePageContent.lumen(versionID: SampleStorePageContent.editableVersionID)

    private func waiting(_ edit: (inout StoreListing) -> Void) -> [PendingChange] {
        var listing = StorePageSampleData.fetchedListing
        edit(&listing)
        return SampleStorePageContent.pendingChanges(for: listing)
    }

    private func texts(_ changes: [PendingChange], locale: StoreLocale = .englishUS, appID: StoreApp.ID = SampleApps.AppID.lumen)
        -> [ListingField: String]
    {
        WaitingListingTexts(appID: appID, content: content, draft: nil).texts(in: changes, locale: locale, fields: DevicePageTexts.fields)
    }

    @Test func aSubtitleThatWaitsIsInItsLanguageOnly() {
        let changes = waiting { $0.edit(.subtitle, in: .englishUS, to: "A minute on your wrist") }
        #expect(texts(changes) == [.subtitle: "A minute on your wrist"])
        #expect(texts(changes, locale: .german).isEmpty)
    }

    @Test func textsThePageDoesntShowAreLeftOut() {
        #expect(texts(waiting { $0.edit(.keywords, in: .englishUS, to: "journal,diary") }).isEmpty)
    }

    @Test func thePageTakesThemOverTheLiveOnes() {
        let live = DevicePageTexts(content: content, locale: .englishUS, appName: "Lumen")
        let after = live.applying([.subtitle: "New"])
        #expect(after.subtitle == "New")
        #expect(after.name == live.name)
        #expect(DevicePageTexts(content: nil, locale: .englishUS, appName: "Lumen").name == "Lumen", "Until the texts are read")
    }
}
