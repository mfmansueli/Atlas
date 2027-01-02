//
//  PageTestPeopleSheet.swift
//  Atlas
//

import SwiftUI

/// Change… (not drawn): how many of the page's visitors see a version.
struct PageTestPeopleSheet: View {
    let model: PageTestModel
    @State private var traffic: Int

    init(model: PageTestModel) {
        self.model = model
        _traffic = State(initialValue: model.draft.trafficProportion)
    }

    /// The shares offered, with the test's own when it's another.
    private var choices: [Int] {
        Set([25, 50, 75, model.draft.trafficProportion]).sorted()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text("How many people are in the test?", comment: "kind:sheet-title · page test")
                    .atlasTextStyle(.title3)
                    .accessibilityAddTraits(.isHeader)
                Text("More people give an answer sooner. The others see your page now.", comment: "kind:sheet-body · page test")
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                ForEach(choices, id: \.self) { choice in
                    RadioRow(title: title(choice), detail: detail(choice), isSelected: traffic == choice) { traffic = choice }
                        .accessibilityIdentifier("pageTest.people.\(choice)")
                }
            }
            HStack(spacing: Spacing.small) {
                Spacer(minLength: 0)
                Button(String(localized: "Cancel", comment: "kind:button")) { model.sheet = nil }
                    .secondaryButton()
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("pageTest.people.cancel")
                Button(String(localized: "Done", comment: "kind:button")) {
                    model.draft.trafficProportion = traffic
                    model.sheet = nil
                }
                .primaryButton(isDefault: true)
                .accessibilityIdentifier("pageTest.people.done")
            }
        }
        .padding(Spacing.xLarge)
        .frame(width: Metrics.pageTestConfirmSheetWidth)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pageTest.people")
    }

    private func title(_ choice: Int) -> String {
        String(localized: "\(PageTestShare.text(Double(choice))) of people", comment: "kind:label · page test, a share of the page’s visitors")
    }

    /// Nil before there are versions to share it.
    private func detail(_ choice: Int) -> String? {
        let count = model.draft.versions.count
        guard count > 1 else { return nil }
        let each = PageTestShare.text(PageTestShare(traffic: choice, versions: count).version)
        return String(localized: "\(each) see each version", comment: "kind:description · page test; “25% see each version”")
    }
}
