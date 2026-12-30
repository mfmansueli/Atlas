//
//  AnalyticsLinksViewModelTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Links in the Analytics section: the strip, New Link… in the toolbar and
/// what each action says.
@MainActor
@Suite("Analytics · Links in the section")
struct AnalyticsLinksViewModelTests {
    private let app = StoreApp(id: DebugFixtures.AppID.lumen, name: "Lumen", bundleID: "com.northpier.lumen")

    private func model(_ file: CampaignLinksFile, campaigns: CampaignLinksDebugSetup.Campaigns = .board) -> AnalyticsViewModel {
        let links = CampaignLinkStore()
        links.load(file)
        let model = AnalyticsViewModel(app: app, store: DebugCampaignLinksData.store(campaigns), services: SampleAnalyticsServices(), campaignLinks: links)
        model.links.account = DebugCampaignLinksData.account
        model.recompute()
        model.tab = .links
        return model
    }

    @Test func theBoardsFourLinks() {
        let model = model(DebugCampaignLinksData.file(links: DebugCampaignLinksData.links))
        #expect(model.linksReport.rows.map(\.numbers.text) == ["84", "41", "12", "—"])
        #expect(model.linksReport.note?.title == "Podcast has no number yet")
        #expect(model.tabSummaryInputs.links.text == "4 links · 137 downloads")
    }

    @Test func theNumbersDontChangeWithTheSplitShown() {
        let model = model(DebugCampaignLinksData.file(links: DebugCampaignLinksData.links))
        let before = model.linksReport
        model.choose(.device)
        #expect(model.linksReport == before)
        model.choose(.campaign)
        #expect(model.linksReport == before)
    }

    @Test func newLinkIsInTheToolbarOnlyOnLinksWithANumber() {
        let ready = model(DebugCampaignLinksData.file())
        #expect(ready.newLinkActionState == .enabled)
        ready.tab = .overview
        #expect(ready.newLinkActionState == .hidden)
        #expect(model(DebugCampaignLinksData.file(provider: nil)).newLinkActionState == .hidden)
    }

    @Test func copyingSaysSo() throws {
        let model = model(DebugCampaignLinksData.file(links: DebugCampaignLinksData.links))
        var copied: [String] = []
        model.links.copyText = { copied.append($0) }
        let first = try #require(model.linksReport.rows.first)
        model.copyLink(first)
        #expect(copied.count == 1)
        #expect(model.toast?.text == "Link copied.")
        #expect(model.toast?.canUndo == false)
        model.linkWasMade(isNew: true)
        #expect(model.toast?.text == "Link copied. It’s in the list too.")
    }

    @Test func removingSaysTheAddressStillWorksAndUndoBringsItBack() throws {
        let model = model(DebugCampaignLinksData.file(links: DebugCampaignLinksData.links))
        let row = try #require(model.linksReport.rows.first { $0.name == "Launch post" })
        model.removeLink(row)
        #expect(model.toast?.text.contains("still works") == true)
        #expect(model.toast?.canUndo == true)
        #expect(!model.linksReport.rows.contains { $0.name == "Launch post" })
        model.undoToast()
        #expect(model.linksReport.rows.contains { $0.name == "Launch post" })
    }

    @Test func aSuggestionIsOnTheStripAndDismissCanBeUndone() throws {
        let model = model(DebugCampaignLinksData.file(suggestions: DebugCampaignLinksData.suggestions))
        #expect(model.tabSummaryInputs.links.text == "1 suggested")
        try model.dismissLinkSuggestion(#require(model.links.links.suggestions.first))
        #expect(model.links.links.suggestions.isEmpty)
        model.undoToast()
        #expect(model.links.links.suggestions.count == 1)
    }

    @Test(arguments: CampaignLinksDebugScenes.ids)
    func everySceneHasItsState(id: String) {
        #expect(CampaignLinksDebugScenes.setup(for: id) != nil)
    }
}
#endif
