//
//  StopPromotingSheet.swift
//  Atlas
//

import SwiftUI

/// Stop Promoting…'s confirmation (risk level 3): what, who, when and how
/// to undo, then Add to Review & Push.
struct StopPromotingSheet: View {
    let model: PromotedPurchasesModel
    let owner: PromotedPurchaseOwner

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PromotedSheetBody {
                PromotedSheetHeader(
                    title: String(localized: "Stop promoting \(name)?", comment: "kind:sheet-title"),
                    subtitle: String(localized: "It goes when you push.", comment: "kind:sheet-body · Stop Promoting")
                )
                Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: Spacing.large, verticalSpacing: Spacing.small) {
                    ForEach(rows, id: \.0) { row in
                        GridRow {
                            Text(row.0)
                                .atlasTextStyle(.callout)
                                .foregroundStyle(Palette.label2)
                            Text(row.1)
                                .atlasTextStyle(.callout)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            PromotedSheetFooter(
                note: String(localized: "Nothing is sent until you push.", comment: "kind:footnote"),
                canAdd: true,
                onCancel: { model.sheet = .edit(owner) },
                onAdd: {
                    model.stop(owner)
                    model.sheet = nil
                }
            )
        }
        .frame(width: Metrics.promotedSheetWidth)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pricing.promoted.stopSheet")
    }

    private var name: String { model.name(of: owner) }

    private var rows: [(String, String)] {
        [
            (String(localized: "What", comment: "kind:field-label"), PromotedPurchaseChangeBuilder.stopDetail(appName: model.app.name)),
            (
                String(localized: "Who sees it", comment: "kind:field-label"),
                String(localized: "Everyone who looks at \(model.app.name) on the App Store.", comment: "kind:description · Stop Promoting")
            ),
            (
                String(localized: "When", comment: "kind:field-label"),
                String(localized: "The next time you push from Review & Push.", comment: "kind:description")
            ),
            (
                String(localized: "Undo", comment: "kind:field-label"),
                String(localized: "Undo before you push. Later, promote it again: its approved picture stays.", comment: "kind:description · Stop Promoting")
            ),
        ]
    }
}
