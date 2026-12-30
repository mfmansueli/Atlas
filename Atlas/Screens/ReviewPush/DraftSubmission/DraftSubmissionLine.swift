//
//  DraftSubmissionLine.swift
//  Atlas
//

import SwiftUI

/// Under a heading whose changes belong to something in a draft
/// submission: why they can't go, that nothing is lost, and the button
/// that takes it out.
struct DraftSubmissionLine: View {
    let title: String
    let appID: StoreApp.ID
    let items: [DraftSubmissionItem]
    let drafts: DraftSubmissionCenter

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                Image(systemName: "tray.full")
                    .foregroundStyle(Palette.warn)
                    .accessibilityHidden(true)
                Text(Self.text(count: items.count))
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: Spacing.small)
                TakeOutOfDraftButton(title: title, appID: appID, items: items, drafts: drafts)
            }
            if let problem = drafts.problem(with: items) {
                DraftSubmissionProblemLine(text: problem)
            }
        }
        .font(.subheadline)
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.small)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("review.draft")
    }

    static func text(count: Int) -> String {
        count == 1
            ? String(
                localized: "In a draft submission, so Apple won’t take it yet. Add it again when you submit.",
                comment: "kind:description · Review & Push, under the heading of something in a draft submission"
            )
            : String(
                localized: "\(count) of these are in a draft submission, so Apple won’t take them yet. Add them again when you submit.",
                comment: "kind:description · Review & Push, under the heading of products in a draft submission"
            )
    }
}

#Preview {
    DraftSubmissionLine(
        title: "Harvest Challenge", appID: "1", items: [DraftSubmissionItem(id: "item", relationship: "appEvent", resourceID: "event")],
        drafts: DraftSubmissionCenter(queue: ChangeQueue()) { nil }
    )
    .environment(WorkspaceNavigator())
    .frame(width: 700)
}
