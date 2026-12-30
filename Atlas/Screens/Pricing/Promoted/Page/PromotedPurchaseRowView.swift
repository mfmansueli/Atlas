//
//  PromotedPurchaseRowView.swift
//  Atlas
//

import SwiftUI

/// A promoted purchase's row (PromotedRow, README-DS §24): the handle, its
/// picture, name and state, what it is and costs, and what to do next.
struct PromotedPurchaseRowView: View {
    let row: PromotedPurchaseRow
    let count: Int
    let canMove: Bool
    /// A new order waits: "1st, was 2nd".
    let showsPosition: Bool
    /// Its Replace Picture… is the page's filled button.
    let isPrimary: Bool
    let isChosen: Bool
    let model: PromotedPurchasesModel

    @State private var isTargeted = false
    @Environment(\.openURL) private var openURL
    @Environment(ProGate.self) private var pro: ProGate?

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.medium) {
            handle
            PromotedPictureView(source: row.picture)
                .opacity(dimming)
            if row.isRejected {
                // Two buttons: under the text when they don't fit beside it.
                ViewThatFits(in: .horizontal) {
                    beside
                    VStack(alignment: .leading, spacing: Spacing.small) {
                        texts
                        FlowLayout { buttons }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                beside
            }
        }
        .padding(.vertical, Spacing.medium)
        .background {
            RoundedRectangle(cornerRadius: Radius.field, style: .continuous)
                .fill(isTargeted ? Palette.accentTint : isChosen ? Palette.fill1 : .clear)
                .padding(.horizontal, -Spacing.small)
                .padding(.vertical, Spacing.xxSmall)
        }
        .contentShape(Rectangle())
        .modifier(PromotedRowDrag(owner: canMove ? row.owner : nil, isTargeted: $isTargeted) { dropped in
            model.move(dropped, to: row.owner)
        })
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pricing.promoted.row.\(row.owner.id)")
    }

    private var beside: some View {
        HStack(alignment: .center, spacing: Spacing.medium) {
            texts
                .frame(maxWidth: .infinity, alignment: .leading)
            if showsPosition { position }
            HStack(spacing: Spacing.small) { buttons }.fixedSize()
        }
    }

    /// A row that leaves is dimmed until the push; its Undo isn't.
    private var dimming: Double { row.isLeaving ? 0.45 : 1 }

    private var handle: some View {
        Image(systemName: "line.3.horizontal")
            .foregroundStyle(Palette.label3)
            .frame(width: Metrics.promotedHandleWidth)
            .opacity(canMove ? 1 : 0)
            .help(Text("Drag to change the order, or press ⌥↑ or ⌥↓", comment: "kind:tooltip · a promoted purchase's handle"))
            .accessibilityHidden(true)
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: Spacing.tiny) {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                // The state goes under a name too long to have it beside.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Spacing.small) { nameAndState }
                    VStack(alignment: .leading, spacing: Spacing.tiny) { nameAndState }
                }
                Text(row.line)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .lineLimit(1)
                    .opacity(dimming)
                if let note = row.text.note {
                    Text(note)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(row.isRejected ? Palette.err : Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(row.accessibilityLabel(count: count)))
            .accessibilityActions {
                if canMove, model.canMove(row.owner, by: -1) {
                    Button(String(localized: "Move Up", comment: "kind:button · VoiceOver, a promoted purchase")) { model.move(row.owner, by: -1) }
                }
                if canMove, model.canMove(row.owner, by: 1) {
                    Button(String(localized: "Move Down", comment: "kind:button · VoiceOver, a promoted purchase")) { model.move(row.owner, by: 1) }
                }
            }
            .accessibilityIdentifier("pricing.promoted.row.\(row.owner.id).text")
            if row.isRejected {
                // Apple's API has no reason: the message says it.
                Button(String(localized: "Read the Message", comment: "kind:button · opens App Store Connect after a rejection")) {
                    openURL(AppStoreConnectWebPage.distribution(appID: model.app.id))
                }
                .plainButton()
                .help(Text("Apple says why in App Store Connect, under App Review.", comment: "kind:tooltip"))
                .accessibilityIdentifier("pricing.promoted.row.\(row.owner.id).message")
            }
        }
    }

    @ViewBuilder
    private var nameAndState: some View {
        Text(row.name)
            .atlasTextStyle(.headline)
            .lineLimit(1)
            .opacity(dimming)
        Pill(text: row.text.pill.text, style: row.text.pill.style)
            .fixedSize()
    }

    @ViewBuilder
    private var position: some View {
        if let position = row.position {
            VStack(alignment: .trailing, spacing: 0) {
                Text(PromotedPurchaseText.ordinal(position))
                    .atlasTextStyle(.headline)
                if let former = row.formerPosition {
                    Text("was \(PromotedPurchaseText.ordinal(former))", comment: "kind:label · a promoted purchase's place before the new order: was 2nd")
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                }
            }
            .fixedSize()
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("pricing.promoted.row.\(row.owner.id).position")
        }
    }

    @ViewBuilder
    private var buttons: some View {
        if row.isLeaving {
            Button(String(localized: "Undo", comment: "kind:button")) { model.keepPromoting(row.owner) }
                .plainButton()
                .accessibilityLabel(Text("Keep promoting \(row.name)", comment: "kind:accessibility-label"))
                .accessibilityIdentifier("pricing.promoted.row.\(row.owner.id).undo")
        } else if row.isRejected {
            Button { pro.require(.promotedPicture) { model.sheet = .edit(row.owner) } } label: { MakePictureLabel(isFree: pro.showsMarks) }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .accessibilityIdentifier("pricing.promoted.row.\(row.owner.id).make")
            replace
        } else {
            Button(String(localized: "Edit…", comment: "kind:button")) { model.sheet = .edit(row.owner) }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .accessibilityLabel(Text("Edit \(row.name)", comment: "kind:accessibility-label"))
                .accessibilityIdentifier("pricing.promoted.row.\(row.owner.id).edit")
        }
    }

    @ViewBuilder
    private var replace: some View {
        let button = Button(String(localized: "Replace Picture…", comment: "kind:button")) { model.sheet = .edit(row.owner) }
            .controlSize(.regular)
            .accessibilityIdentifier("pricing.promoted.row.\(row.owner.id).replace")
        if isPrimary {
            button.buttonStyle(.borderedProminent)
        } else {
            button.buttonStyle(.bordered)
        }
    }
}
