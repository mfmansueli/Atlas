//
//  PromotedPurchasesCard.swift
//  Atlas
//

import SwiftUI

/// "3 of 20 promoted": every promoted purchase, in the order people see
/// it. A row moves by dragging it, with ⌥↑ and ⌥↓ on the chosen one, and
/// with Move Up and Move Down for VoiceOver.
struct PromotedPurchasesCard: View {
    let list: PromotedPurchaseList
    let model: PromotedPurchasesModel

    @FocusState private var focus: PromotedPurchaseOwner?

    var body: some View {
        Card {
            header
            VStack(spacing: 0) {
                ForEach(list.rows) { row in
                    if row.id != list.rows.first?.id { Divider() }
                    let canMove = list.count > 1 && !row.isLeaving
                    PromotedPurchaseRowView(
                        row: row, count: list.count, canMove: canMove, showsPosition: list.hasNewOrder,
                        isPrimary: row.id == firstRejected, isChosen: focus == row.owner, model: model
                    )
                    // Chosen to be moved: one alone, or one that leaves, isn't.
                    .focusable(canMove, interactions: .edit)
                    .focusEffectDisabled()
                    .focused($focus, equals: row.owner)
                    .onKeyPress(keys: [.upArrow, .downArrow]) { press in
                        press.key == .upArrow ? key(-1, press, on: row) : key(1, press, on: row)
                    }
                }
            }
        }
        .accessibilityIdentifier("pricing.promoted.list")
        .onChange(of: focus) { _, owner in model.selection = owner }
    }

    /// Replace Picture… is the page's one filled button: on the first
    /// rejected row only.
    private var firstRejected: PromotedPurchaseOwner? {
        list.rows.first(where: \.isRejected)?.id
    }

    private var header: some View {
        HStack(alignment: .center, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(list.title)
                    .atlasTextStyle(.title3)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("pricing.promoted.count")
                Text(list.subtitle)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: Spacing.small)
            if list.hasNewOrder {
                Pill(text: String(localized: "Order not pushed", comment: "kind:pill · promoted purchases"), style: .accent)
                    .accessibilityIdentifier("pricing.promoted.orderNotPushed")
                Button(String(localized: "Undo", comment: "kind:button")) { model.undoOrder() }
                    .plainButton()
                    .accessibilityLabel(Text("Undo the new order", comment: "kind:accessibility-label · promoted purchases"))
                    .accessibilityIdentifier("pricing.promoted.undoOrder")
            }
        }
        .padding(.bottom, Spacing.xxSmall)
    }

    /// ⌥↑ and ⌥↓ move the row; the arrows alone go to the next one.
    private func key(_ offset: Int, _ press: KeyPress, on row: PromotedPurchaseRow) -> KeyPress.Result {
        if press.modifiers.contains(.option) {
            guard model.canMove(row.owner, by: offset) else { return .ignored }
            model.move(row.owner, by: offset)
            return .handled
        }
        guard let index = list.rows.firstIndex(where: { $0.id == row.id }), list.rows.indices.contains(index + offset) else { return .ignored }
        focus = list.rows[index + offset].owner
        return .handled
    }
}
