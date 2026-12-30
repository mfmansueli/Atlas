//
//  PromotePurchaseSheet.swift
//  Atlas
//

import SwiftUI

/// Promote a Purchase… (PromoteSheet, README-DS §24): which purchase, then
/// its picture. Add to Review & Push is on once both are right.
struct PromotePurchaseSheet: View {
    @Bindable var model: PromotedPurchasesModel
    @State private var chosen: PromotedPurchaseOwner?
    @State private var draft: PromotedPictureDraft

    init(model: PromotedPurchasesModel, initial: PromotedPurchaseOwner?) {
        self.model = model
        let choices = model.choices.filter(\.canBePromoted).map(PromotedPurchaseOwner.init(product:))
        _chosen = State(initialValue: initial.flatMap { choices.contains($0) ? $0 : nil } ?? choices.first)
        _draft = State(initialValue: model.makeDraft())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PromotedSheetBody(startsAtEnd: chosen.flatMap(model.run(for:))?.step == .ready) {
                PromotedSheetHeader(
                    title: String(localized: "Promote a Purchase", comment: "kind:sheet-title"),
                    subtitle: String(localized: "Choose what to show, and its picture.", comment: "kind:sheet-body · Promote a Purchase")
                )
                purchases
                PromotedPictureSection(model: model, owner: chosen, draft: draft, current: current)
            }
            PromotedSheetFooter(
                note: String(localized: "Apple reviews the picture first.", comment: "kind:footnote · Promote a Purchase"),
                canAdd: canAdd,
                onCancel: { model.sheet = nil },
                onAdd: add
            )
        }
        .frame(width: Metrics.promotedSheetWidth)
        .task(id: chosen) { if let chosen { await model.readHistory(of: chosen) } }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pricing.promoted.promoteSheet")
    }

    private var current: PromotedPictureSource { chosen.map(model.currentPicture(of:)) ?? .missing }

    private var canAdd: Bool {
        guard let chosen else { return false }
        return (draft.file != nil || current != .missing) && model.conflict(of: draft.file, for: chosen) == nil
    }

    private var purchases: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Text("Purchase", comment: "kind:group-title · Promote a Purchase")
                .atlasTextStyle(.headline)
                .accessibilityAddTraits(.isHeader)
            ViewThatFits(in: .vertical) {
                rows
                ScrollView { rows }
            }
            .frame(maxHeight: Metrics.promotedChoicesMaxHeight)
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pricing.promoted.choices")
    }

    @ViewBuilder
    private var rows: some View {
        let choices = model.choices
        if choices.isEmpty {
            Text("Every purchase is promoted already.", comment: "kind:empty-state · Promote a Purchase")
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
        } else {
            VStack(spacing: 0) {
                ForEach(choices) { product in
                    if product.id != choices.first?.id { Divider() }
                    let owner = PromotedPurchaseOwner(product: product)
                    RadioRow(
                        title: product.name, detail: model.choiceDetail(product), isSelected: chosen == owner, isDisabled: !product.canBePromoted
                    ) { chosen = owner }
                        .padding(.vertical, Spacing.tiny)
                        .accessibilityIdentifier("pricing.promoted.choice.\(product.id)")
                }
            }
        }
    }

    private func add() {
        guard canAdd, let chosen else { return }
        model.promote(chosen, picture: draft.file)
        model.sheet = nil
    }
}
