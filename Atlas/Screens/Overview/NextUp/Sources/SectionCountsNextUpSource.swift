//
//  SectionCountsNextUpSource.swift
//  Atlas
//

import Foundation

/// Suggestions that aren't field suggestions (prices, screenshots, events,
/// product pages, nominations), counted as the sidebar counts them. They
/// are read in their section, so the row goes there.
struct SectionCountsNextUpSource: NextUpSource {
    var counts: [AppWorkspaceSection: Int]
    /// When they last changed, for the order inside a level.
    var date: Date

    /// The sections this source speaks for, in the sidebar's order.
    static let sections: [AppWorkspaceSection] = [.subscriptionPricing, .screenshots, .inAppEvents, .productPages, .nominations]

    func entries(in _: NextUpContext) -> [NextUpEntry] {
        (Self.sections + [.appInformation]).compactMap { section in
            guard let count = counts[section], count > 0 else { return nil }
            let line = Self.line(count)
            return NextUpEntry(
                impact: Self.impact(of: section),
                date: date,
                row: OverviewRowContent(
                    id: "section.\(section.rawValue)", tone: .ai, lead: .symbol(section.systemImage),
                    title: count == 1
                        ? String(localized: "Read 1 suggestion in \(section.title)", comment: "kind:title · an Overview row, a section’s suggestions")
                        : String(localized: "Read \(count) suggestions in \(section.title)", comment: "kind:title · an Overview row, a section’s suggestions"),
                    line: line, action: .effect(.open(section, Self.intent(for: section)))
                ),
                menuDetail: line
            )
        }
    }

    /// What reading them costs: nothing.
    static func line(_ count: Int) -> String {
        count == 1
            ? String(localized: "Nothing changes until you accept it", comment: "kind:description · an Overview row, one suggestion to read")
            : String(localized: "Nothing changes until you accept them", comment: "kind:description · an Overview row, suggestions to read")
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
        case .appInformation: .openAppInformationPage(.appCompliance)
        default: nil
        }
    }
}
