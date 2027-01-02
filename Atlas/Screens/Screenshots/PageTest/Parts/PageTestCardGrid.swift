//
//  PageTestCardGrid.swift
//  Atlas
//

import SwiftUI

/// The page now and the versions, side by side while they fit; each
/// version's buttons come from the page.
struct PageTestCardGrid<Actions: View>: View {
    let model: PageTestModel
    let isCompact: Bool
    /// A version's buttons, by its card.
    @ViewBuilder var actions: (PageTestCard) -> Actions

    var body: some View {
        AdaptiveGridLayout(minimumWidth: Metrics.pageTestCardMinWidth, spacing: Metrics.pageTestCardGap, fillsRow: true) {
            ForEach(model.cards) { card in
                PageTestVersionCard(card: card, model: model, isCompact: isCompact) {
                    if !card.isPageNow { actions(card) }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pageTest.cards")
    }
}

extension PageTestCardGrid where Actions == EmptyView {
    init(model: PageTestModel, isCompact: Bool) {
        self.init(model: model, isCompact: isCompact) { _ in EmptyView() }
    }
}
