//
//  NextUpSidebarDebugScene.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The sidebar's App Information row with 4 answers that block App Review
/// (amber, over 2 purple suggestions), and the version card.
struct NextUpSidebarDebugScene: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            SidebarSectionRow(
                section: .appInformation,
                counts: SectionBadgeCounts([.appInformation: 2, .storePage: 12], blockers: [.appInformation: 4])
            )
            SidebarSectionRow(section: .storePage, counts: SectionBadgeCounts([.appInformation: 2, .storePage: 12], blockers: [.appInformation: 4]))
            VersionStatusFooter(summary: VersionStatusSummary(versionString: "1.2.2", phase: .prepare).preparing(.init(answers: 4))) {}
        }
        .padding(Spacing.large)
        .frame(width: 260)
        .background(Palette.window)
    }
}
#endif
