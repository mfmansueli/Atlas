//
//  VersionTabs.swift
//  Atlas
//

import SwiftUI

/// "On the App Store | Next Version" (README-DS §20): which version the
/// Store Page shows, with its number and where it is. One stop for the
/// keyboard, where ← and → change the tab. Nothing moves when it changes.
struct VersionTabs: View {
    let items: [VersionTabItem]
    @Binding var selection: StoreVersionTab
    /// Each tab as wide as its words, for the smallest window.
    var isCompact = false

    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        HStack(spacing: Metrics.versionTabsPadding) {
            ForEach(items) { item in
                VersionTabButton(item: item, isSelected: item.tab == selection, isCompact: isCompact) {
                    selection = item.tab
                }
            }
        }
        .padding(Metrics.versionTabsPadding)
        .background(Palette.fill2, in: shape)
        .overlay {
            if contrast == .increased { shape.strokeBorder(Palette.separator2, lineWidth: Metrics.versionEdgeContrast) }
        }
        .contentShape(.focusEffect, shape)
        .focusable(interactions: .activate)
        .onMoveCommand(perform: move)
        .transaction { $0.animation = nil }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Version", comment: "kind:field-label · Store Page, the picker with both versions"))
        .accessibilityIdentifier("storePage.versionTabs")
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Metrics.versionTabsRadius, style: .continuous)
    }

    private func move(_ direction: MoveCommandDirection) {
        guard let step = Self.step(for: direction, isRightToLeft: layoutDirection == .rightToLeft) else { return }
        selection = Self.tab(after: selection, by: step, in: items.map(\.tab))
    }

    /// One tab on or back; nil for ↑ and ↓, which stay the page's.
    static func step(for direction: MoveCommandDirection, isRightToLeft: Bool) -> Int? {
        switch direction {
        case .left: isRightToLeft ? 1 : -1
        case .right: isRightToLeft ? -1 : 1
        default: nil
        }
    }

    /// The tab `step` away, staying on the first and the last.
    static func tab(after tab: StoreVersionTab, by step: Int, in tabs: [StoreVersionTab]) -> StoreVersionTab {
        guard let index = tabs.firstIndex(of: tab) else { return tab }
        return tabs[min(max(index + step, 0), tabs.count - 1)]
    }
}

#Preview {
    @Previewable @State var tab = StoreVersionTab.next
    VersionTabs(
        items: [
            VersionTabItem(tab: .live, title: "On the App Store", number: "1.3", state: "what people see", symbol: "checkmark.circle"),
            VersionTabItem(tab: .next, title: "Next Version", number: "1.4", state: "32 suggestions", symbol: "doc.text"),
        ],
        selection: $tab
    )
    .padding()
}
