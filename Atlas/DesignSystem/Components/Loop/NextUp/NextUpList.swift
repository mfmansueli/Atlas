//
//  NextUpList.swift
//  Atlas
//

import SwiftUI

/// The card that holds a Loop list (README-DS §18.3, board 97): a header
/// (title in Title 3, the summary in Callout label2, an optional
/// accessory at the trailing edge), the groups by impact with their
/// titles in Subheadline semibold label2, at most 6 items and then “Show
/// N More”, and an optional footer line (“Ordered by impact: App Review,
/// revenue, reach, polish.”). `row` draws each item, usually a
/// `NextUpItem`; its second argument is true for the list's first item,
/// the only one that may use a Primary button.
///
/// Loading, empty and error are the caller's: show a skeleton, a small
/// `ContentUnavailableView` or `AppleErrorCopy` in place of the list.
struct NextUpList<Item: Identifiable, Row: View, Accessory: View>: View {
    let title: String
    var summary: String?
    let groups: [NextUpGroup<Item>]
    var footer: String?
    @ViewBuilder let row: (Item, Bool) -> Row
    @ViewBuilder let accessory: () -> Accessory

    @State private var showsAll = false

    init(
        title: String,
        summary: String? = nil,
        groups: [NextUpGroup<Item>],
        footer: String? = nil,
        @ViewBuilder row: @escaping (Item, Bool) -> Row,
        @ViewBuilder accessory: @escaping () -> Accessory
    ) {
        self.title = title
        self.summary = summary
        self.groups = groups
        self.footer = footer
        self.row = row
        self.accessory = accessory
    }

    var body: some View {
        let limited = NextUpGroup.limited(groups, to: showsAll ? Int.max : Metrics.nextUpLimit)
        let firstID = groups.first?.items.first?.id
        Card(padding: Spacing.large) {
            header
            VStack(alignment: .leading, spacing: 0) {
                ForEach(limited.shown) { group in
                    if let groupTitle = group.title {
                        Text(groupTitle)
                            .atlasTextStyle(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(Palette.label2)
                            .padding(.top, Spacing.small)
                            .accessibilityAddTraits(.isHeader)
                    }
                    ForEach(Array(group.items.enumerated()), id: \.element.id) { index, item in
                        if index > 0 { Divider() }
                        row(item, item.id == firstID)
                    }
                }
            }
            if limited.hiddenCount > 0 {
                Button(String(localized: "Show \(limited.hiddenCount) More", comment: "kind:button")) {
                    showsAll = true
                }
                .plainButton()
                .accessibilityIdentifier("nextUp.showMore")
            }
            if let footer {
                Divider()
                Text(footer)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(title)
                    .atlasTextStyle(.title3)
                    .accessibilityAddTraits(.isHeader)
                if let summary {
                    Text(summary)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            accessory()
        }
    }
}

extension NextUpList where Accessory == EmptyView {
    init(
        title: String,
        summary: String? = nil,
        groups: [NextUpGroup<Item>],
        footer: String? = nil,
        @ViewBuilder row: @escaping (Item, Bool) -> Row
    ) {
        self.init(title: title, summary: summary, groups: groups, footer: footer, row: row) { EmptyView() }
    }
}
