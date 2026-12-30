//
//  CampaignLinksDebugSetup.swift
//  Atlas
//

#if DEBUG
import Foundation

/// What a board 109 scene sets on Analytics → Links: the links and the
/// provider number kept, the number typed, New Link open, and its toast.
struct CampaignLinksDebugSetup {
    /// Which campaigns Apple's reports name.
    enum Campaigns {
        case board
        case elsewhere
        case none
    }

    /// New Link, open.
    struct Sheet {
        var name = ""
        var page: CampaignLinkPage?
    }

    var file = CampaignLinksFile()
    var typedProvider = ""
    var sheet: Sheet?
    /// Copy on the first row, pressed.
    var copiesFirst = false
    /// The sheet's Copy Link, pressed a moment ago.
    var justMade = false
    /// Off the list, with Undo.
    var removes: String?

    /// Once, when the section opens: a scene is made again on every render.
    @MainActor
    func apply(to model: AnalyticsViewModel) {
        model.links.account = DebugCampaignLinksData.account
        model.links.store.load(file)
        model.providerDraft = typedProvider
        if let sheet {
            model.links.startNewLink(page: sheet.page)
            model.links.newLink?.name = sheet.name
        }
        if copiesFirst, let row = model.linksReport.rows.first { model.copyLink(row) }
        if justMade { model.linkWasMade(isNew: true) }
        if let removes, let row = model.linksReport.rows.first(where: { $0.name == removes }) { model.removeLink(row) }
    }
}
#endif
