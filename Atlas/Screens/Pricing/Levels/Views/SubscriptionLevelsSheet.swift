//
//  SubscriptionLevelsSheet.swift
//  Atlas
//

import SwiftUI

/// Change Levels: every plan of a subscription group with its level, 1 the
/// highest, as App Store Connect's Edit Order sets them for the whole group
/// at once. Plans may share a level. Add to Review & Push queues one
/// change with the plans that move; nothing moves until the push.
struct SubscriptionLevelsSheet: View {
    let levels: SubscriptionLevels
    let onCancel: () -> Void
    let onAdd: ([String: Int]) -> Void

    @State private var wanted: [String: Int]

    init(levels: SubscriptionLevels, onCancel: @escaping () -> Void, onAdd: @escaping ([String: Int]) -> Void) {
        self.levels = levels
        self.onCancel = onCancel
        self.onAdd = onAdd
        _wanted = State(initialValue: Dictionary(uniqueKeysWithValues: levels.plans.compactMap { plan in plan.level.map { (plan.id, $0) } }))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Form {
                Section {
                    ForEach(levels.plans, content: row)
                } footer: {
                    notes
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            Divider()
            footer
        }
        .frame(width: Metrics.levelsSheetWidth)
        .frame(minHeight: Metrics.levelsSheetMinHeight, maxHeight: Metrics.levelsSheetMaxHeight)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pricing.levels")
    }

    private var problem: SubscriptionLevelProblem? { levels.problems(for: wanted).first }

    /// Something differs from what waits or from App Store Connect.
    private var isChanged: Bool {
        levels.plans.contains { wanted[$0.id] != $0.level }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text("Order of Plans", comment: "kind:sheet-title · the levels in a subscription group")
                .atlasTextStyle(.title2)
            Text("Level 1 offers the most. Plans with the same content can share a level.", comment: "kind:sheet-body")
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, Spacing.xLarge)
        .padding(.top, Spacing.xLarge)
    }

    private func row(_ plan: SubscriptionLevelPlan) -> some View {
        Picker(selection: level(of: plan)) {
            if wanted[plan.id] == nil {
                Text(SubscriptionLevelText.value(nil)).tag(Int?.none)
            }
            ForEach(Array(levels.choices), id: \.self) { level in
                Text(SubscriptionLevelText.level(level)).tag(Int?.some(level))
            }
        } label: {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(plan.name)
                    .atlasTextStyle(.body)
                Text(caption(plan))
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
            }
        }
        .accessibilityLabel(Text("\(plan.name), \(caption(plan))", comment: "kind:accessibility-label"))
        .accessibilityIdentifier("pricing.levels.\(plan.productID)")
    }

    private func caption(_ plan: SubscriptionLevelPlan) -> String {
        var parts = [plan.durationText]
        if plan.isNew { parts.append(String(localized: "new, in Review & Push", comment: "kind:label · a plan App Store Connect doesn’t have yet")) }
        if plan.isWithAppReview { parts.append(String(localized: "with App Review", comment: "kind:label · a plan App Review has")) }
        return parts.filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private func level(of plan: SubscriptionLevelPlan) -> Binding<Int?> {
        Binding { wanted[plan.id] } set: { wanted[plan.id] = $0 }
    }

    private var notes: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            if let problem {
                InlineMessage.error(problem.message)
                    .accessibilityIdentifier("pricing.levels.problem")
            } else if let plan = levels.moved(by: wanted).first(where: \.isWithAppReview) {
                InlineMessage.warning(String(
                    localized: "\(plan.name) is with App Review. Apple may keep its level until the review ends.", comment: "kind:warning"
                ))
                .accessibilityIdentifier("pricing.levels.review")
            }
            Text(SubscriptionLevelText.subscribers)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("pricing.levels.subscribers")
        }
        .atlasTextStyle(.subheadline)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var footer: some View {
        HStack {
            Spacer()
            Button("Cancel", action: onCancel)
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("pricing.levels.cancel")
            Button("Add to Review & Push") { onAdd(wanted) }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(problem != nil || !isChanged)
                .accessibilityIdentifier("pricing.levels.add")
        }
        .buttonBorderShape(.capsule)
        .padding(.horizontal, Spacing.xLarge)
        .padding(.vertical, Spacing.medium)
    }
}
