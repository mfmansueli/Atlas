//
//  CatalogSelectionSection.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The sidebar's rows on the three backgrounds a selected row has: none,
/// grey (the list isn't focused) and the accent colour (it is).
struct CatalogSelectionSection: View {
    private static let counts = SectionBadgeCounts(
        [.storePage: 32, .screenshots: 4, .reviews: 3], newFindings: 2, needsYou: [.screenshots], blockers: [.appInformation: 4]
    )
    private static let sections: [AppWorkspaceSection] = [.overview, .storePage, .screenshots, .appInformation, .analytics]

    var body: some View {
        CatalogSection(
            title: "Selected rows",
            note: "On the accent colour the symbol, the name and a grey count turn white; purple and amber counts get a light edge."
        ) {
            HStack(alignment: .top, spacing: Spacing.large) {
                rows(fill: .clear, prominence: .standard)
                rows(fill: Palette.fill2, prominence: .standard)
                rows(fill: Palette.accent, prominence: .increased)
            }
        }
    }

    private func rows(fill: Color, prominence: BackgroundProminence) -> some View {
        VStack(spacing: Spacing.xxSmall) {
            ForEach(Self.sections) { section in
                SidebarSectionRow(section: section, counts: Self.counts, isSelected: prominence == .increased)
                    .padding(.horizontal, Spacing.small)
                    .frame(height: 28)
                    .background(fill, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
                    .environment(\.backgroundProminence, prominence)
            }
        }
        .frame(width: 220)
    }
}
#endif
