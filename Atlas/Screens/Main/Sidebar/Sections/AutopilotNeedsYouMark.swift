//
//  AutopilotNeedsYouMark.swift
//  Atlas
//

import SwiftUI

/// The sidebar's mark on a section where Autopilot waits for the person
/// (“Autopilot needs you · Your turn”): the toolbar's solid purple, with
/// its sparkle, as tall as the counts beside it, and the same light edge on
/// the selected row.
struct AutopilotNeedsYouMark: View {
    var body: some View {
        Image(systemName: "sparkle")
            .font(.footnote.weight(.bold))
            .foregroundStyle(Palette.aiFillLabel)
            .frame(width: 17, height: 17)
            .background(Palette.aiFill, in: Circle())
            .modifier(SelectionRing(shape: Circle()))
            .help("Autopilot needs you")
            .accessibilityIdentifier("sidebar.autopilotNeedsYou")
    }
}

#Preview {
    SidebarSectionRow(section: .screenshots, counts: SectionBadgeCounts([.screenshots: 3], needsYou: [.screenshots]))
        .padding()
        .frame(width: 260)
}
