//
//  SectionCountsNextUpSource.swift
//  Atlas
//

import Foundation

/// The suggestions counted per section that aren't field suggestions
/// (board 97): prices, captions, In-App Events' languages, product pages
/// and nominations, one item per section, from the same counts the
/// sidebar shows (`SectionBadgeCounts`). Store Page and App Information
/// count field suggestions, which `SuggestionsNextUpSource` groups.
struct SectionCountsNextUpSource: NextUpSource {
    var counts: [AppWorkspaceSection: Int]
    /// When they last changed, for the order inside a level.
    var date: Date

    /// The sections this source speaks for, in the sidebar's order.
    static let sections: [AppWorkspaceSection] = [.subscriptionPricing, .screenshots, .inAppEvents, .productPages, .nominations]

    func entries(in _: NextUpContext) -> [NextUpEntry] {
        Self.sections.compactMap { section in
            guard let count = counts[section], count > 0 else { return nil }
            let review = String(localized: "Review")
            return NextUpEntry(
                id: "section.\(section.rawValue)",
                impact: Self.impact(of: section),
                date: date,
                tone: .ai,
                systemImage: section.systemImage,
                title: count == 1
                    ? String(localized: "1 suggestion in \(section.title)", comment: "kind:title · Next up, a section’s suggestions")
                    : String(localized: "\(count) suggestions in \(section.title)", comment: "kind:title · Next up, a section’s suggestions"),
                why: String(localized: "Nothing changes until you accept them.", comment: "kind:description · Next up, suggestions to accept"),
                pills: [NextUpEntry.Pill(text: String(localized: "Suggested", comment: "kind:pill · Next up"), style: .machineTranslated)],
                action: NextUpAction(title: review, style: .secondary, effect: .open(section, Self.intent(for: section))),
                menuDetail: String(localized: "Suggested · \(review)", comment: "kind:description · menu bar, Next up line")
            )
        }
    }

    static func impact(of section: AppWorkspaceSection) -> NextUpImpact {
        switch section {
        case .subscriptionPricing: .revenue
        case .screenshots, .inAppEvents, .productPages, .storePage: .reach
        default: .polish
        }
    }

    private static func intent(for section: AppWorkspaceSection) -> WorkspaceIntent? {
        switch section {
        case .subscriptionPricing: .reviewSuggestions
        default: nil
        }
    }
}
