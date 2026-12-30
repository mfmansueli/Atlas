//
//  CampaignLinksDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Board 109's DEBUG scenes (`-AtlasDebugScene <id>`), Analytics → Links on
/// Lumen Journal:
///
/// - `lk-first` (no provider number yet), `lk-found` (the number read in
///   the pasted link), `lk-bad` (a text without one).
/// - `lk-list` (four links), `lk-copy` (Copy pressed), `lk-wait` (a link
///   made a moment ago), `lk-outside` (links made in App Store Connect,
///   found in the reports), `lk-empty` (a number and no links),
///   `lk-removed` (a link taken off the list, with Undo).
/// - `lk-new` and `lk-page` (New Link, for Lumen's page and a product
///   page), `lk-new-first` (it asks for the number too), `lk-new-error`
///   (a letter Apple doesn't take).
/// - `lk-suggested`: a link an assistant suggested.
/// - `lk-breakdown`: Break It Down by campaign, whose split menu names it
///   in a narrow window too.
enum CampaignLinksDebugScenes {
    typealias Data = DebugCampaignLinksData
    typealias Setup = CampaignLinksDebugSetup

    static let ids = [
        "lk-first", "lk-found", "lk-bad", "lk-list", "lk-copy", "lk-wait", "lk-outside", "lk-empty", "lk-removed", "lk-new", "lk-page",
        "lk-new-first", "lk-new-error", "lk-suggested", "lk-breakdown",
    ]

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard let (setup, campaigns) = setup(for: id) else { return nil }
        var launch = AnalyticsDebugLaunch(tab: .links, links: setup)
        if id == "lk-breakdown" {
            launch.tab = .breakDown
            launch.dimension = .campaign
        }
        return AnalyticsDebugScenes.scene(store: Data.store(campaigns), launch: launch)
    }

    static func setup(for id: String) -> (Setup, Setup.Campaigns)? {
        let board = Data.file(links: Data.links)
        let first = Data.file(provider: nil)
        switch id {
        case "lk-first": return (Setup(file: first), .none)
        case "lk-found":
            return (Setup(file: first, typedProvider: "https://apps.apple.com/app/apple-store/id6478?pt=118834&ct=test&mt=8"), .none)
        case "lk-bad": return (Setup(file: first, typedProvider: "https://apps.apple.com/app/id6478"), .none)
        case "lk-list", "lk-breakdown": return (Setup(file: board), .board)
        case "lk-copy": return (Setup(file: board, copiesFirst: true), .board)
        case "lk-wait": return (Setup(file: Data.file(links: Data.newLinks), justMade: true), .none)
        case "lk-outside": return (Setup(file: Data.file()), .elsewhere)
        case "lk-empty": return (Setup(file: Data.file()), .none)
        case "lk-removed": return (Setup(file: board, removes: "Launch post"), .board)
        case "lk-new": return (Setup(file: board, sheet: .init(name: "Newsletter January")), .board)
        case "lk-page": return (Setup(file: board, sheet: .init(name: "Instagram story", page: Data.diary)), .board)
        case "lk-new-first": return (Setup(file: first, sheet: .init(name: "Newsletter December")), .none)
        case "lk-new-error": return (Setup(file: board, sheet: .init(name: "Boletín diciembre")), .board)
        case "lk-suggested": return (Setup(file: Data.file(links: Data.links, suggestions: Data.suggestions)), .board)
        default: return nil
        }
    }
}
#endif
