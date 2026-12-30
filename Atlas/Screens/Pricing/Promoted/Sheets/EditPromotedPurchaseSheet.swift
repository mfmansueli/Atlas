//
//  EditPromotedPurchaseSheet.swift
//  Atlas
//

import SwiftUI

/// Edit… on a promoted purchase: its picture, and Stop Promoting….
struct EditPromotedPurchaseSheet: View {
    @Bindable var model: PromotedPurchasesModel
    let owner: PromotedPurchaseOwner
    @State private var draft: PromotedPictureDraft

    init(model: PromotedPurchasesModel, owner: PromotedPurchaseOwner) {
        self.model = model
        self.owner = owner
        _draft = State(initialValue: model.makeDraft())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PromotedSheetBody {
                PromotedSheetHeader(title: model.name(of: owner), subtitle: subtitle)
                PromotedPictureSection(
                    model: model, owner: owner, draft: draft, current: model.currentPicture(of: owner), note: note
                )
                stop
            }
            PromotedSheetFooter(
                note: String(localized: "Apple reviews a new picture first.", comment: "kind:footnote · a promoted purchase's sheet"),
                canAdd: draft.file != nil && model.conflict(of: draft.file, for: owner) == nil,
                onCancel: { model.sheet = nil },
                onAdd: {
                    if let file = draft.file { model.setPicture(file, for: owner) }
                    model.sheet = nil
                }
            )
        }
        .frame(width: Metrics.promotedSheetWidth)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pricing.promoted.editSheet")
    }

    private var subtitle: String {
        model.product(for: owner).map { PromotedPurchaseText.kindLine($0, price: model.price($0)) }
            ?? String(localized: "A promoted purchase", comment: "kind:sheet-body")
    }

    /// Only added, not pushed: nothing to take back from the App Store.
    private var isOnlyAdded: Bool { model.content.promotion(of: owner) == nil }

    private var note: String? {
        guard model.state.status(of: owner).isLive else { return nil }
        return String(localized: "The one on the App Store stays until Apple approves a new one.", comment: "kind:hint · a promoted purchase's picture")
    }

    private var stop: some View {
        HStack(alignment: .center, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text("Stop promoting it", comment: "kind:group-title · a promoted purchase's sheet")
                    .atlasTextStyle(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text(isOnlyAdded
                    ? String(localized: "Nothing was sent. It leaves Review & Push.", comment: "kind:description · a purchase that's only added")
                    : PromotedPurchaseChangeBuilder.stopDetail(appName: model.app.name))
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(isOnlyAdded
                ? String(localized: "Don’t Promote", comment: "kind:button · takes back a purchase that was only added")
                : String(localized: "Stop Promoting…", comment: "kind:button"), role: .destructive)
            {
                if isOnlyAdded {
                    model.stop(owner)
                    model.sheet = nil
                } else {
                    model.sheet = .stop(owner)
                }
            }
            .destructiveButton()
            .controlSize(.large)
            .accessibilityIdentifier("pricing.promoted.edit.stop")
        }
    }
}
