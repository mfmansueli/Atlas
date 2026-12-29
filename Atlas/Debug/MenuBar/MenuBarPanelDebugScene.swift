//
//  MenuBarPanelDebugScene.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The real panel (`MenuBarPanel`) with the many-apps menu, under a made-up
/// icon placed low, as on a screen too short for it: the panel has to end
/// above the screen's bottom with its first line right under the icon.
struct MenuBarPanelDebugScene: View {
    /// The icon's height above the bottom of the screen.
    private static let iconHeight: CGFloat = 620

    @State private var panel: MenuBarPanel?

    var body: some View {
        Text(verbatim: "The menu opens in its own panel")
            .atlasTextStyle(.callout)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle("Atlas")
            .onAppear(perform: open)
            .onDisappear { panel?.close() }
    }

    private func open() {
        guard panel == nil, let screen = NSScreen.main?.visibleFrame else { return }
        let icon = NSRect(x: screen.midX, y: screen.minY + Self.iconHeight, width: 24, height: 24)
        let menu = MenuBarMenuView(
            snapshot: MenuBarManyAppsDebugData.snapshot, actions: MenuBarActions(), maxHeight: MenuBarPanel.room(below: icon)
        )
        let panel = MenuBarPanel(content: menu, cornerRadius: Radius.card)
        panel.closesWhenInactive = false
        panel.show(below: icon)
        self.panel = panel
    }
}
#endif
