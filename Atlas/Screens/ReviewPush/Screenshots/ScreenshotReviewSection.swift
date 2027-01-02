//
//  ScreenshotReviewSection.swift
//  Atlas
//

import SwiftUI

/// One app's screenshots in review: "LUMEN JOURNAL · SCREENSHOTS · VERSION
/// 1.4", why nothing can go when the version is live, Apple Watch's new size
/// in one group when it changes, and a group per set.
struct ScreenshotReviewSection: View {
    let plan: ScreenshotPushPlan
    let viewModel: ReviewPushViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            Text(plan.heading.uppercased())
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.label2)
                .padding(.top, Spacing.xxSmall)
                .padding(.horizontal, Spacing.small)
                .accessibilityAddTraits(.isHeader)
            if let reason = plan.blockedReason {
                let draft = viewModel.drafts.item(forVersion: plan.version.id).map { [$0] } ?? []
                Banner(kind: .warning, title: String(localized: "These images can’t be pushed yet."), message: reason) {
                    if !draft.isEmpty {
                        TakeOutOfDraftButton(title: plan.heading, appID: plan.appID, items: draft, drafts: viewModel.drafts)
                    }
                }
                .padding(.horizontal, -Spacing.large)
                .accessibilityIdentifier("review.shots.blocked")
                if let problem = viewModel.drafts.problem(with: draft) {
                    DraftSubmissionProblemLine(text: problem)
                        .padding(.horizontal, Spacing.small)
                }
            }
            let swap = plan.sizeSwap
            if let swap {
                ScreenshotSizeSwapView(swap: swap, viewModel: viewModel, primaryLocaleName: plan.primaryLocaleName)
            }
            ForEach(plan.groups.filter { swap == nil || $0.displayType != .watch }) { group in
                ScreenshotReviewGroupView(group: group, viewModel: viewModel, primaryLocaleName: plan.primaryLocaleName)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("review.shots.section.\(plan.appID)")
    }
}
