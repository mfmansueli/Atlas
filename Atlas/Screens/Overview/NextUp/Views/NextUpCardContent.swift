//
//  NextUpCardContent.swift
//  Atlas
//

import SwiftUI

/// Next up at the top of an app's Overview (README-DS §18.3, board 97):
/// what needs the person, by impact, at most 6 before Show N More, the
/// rule of the order underneath. Loading is a grey skeleton; empty says
/// “Nothing needs you”; when Apple didn't answer, the last list stays
/// under one line that says from when. The first item (or the card)
/// carries the tour's “Start here” tip (board 102).
struct NextUpCardContent: View {
    let state: NextUpCardState
    var footer = NextUpSnapshot.footer
    /// Under “Nothing needs you”: "1.2.2 is live and every suggestion is
    /// decided. Results keep reading what you changed."
    var emptyText: String
    var perform: (NextUpEffect) -> Void = { _ in }
    var tryAgain: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            switch state {
            case let .loading(appName):
                loading(appName)
            case let .ready(snapshot):
                list(snapshot)
            case let .failed(snapshot, listedAt):
                VStack(alignment: .leading, spacing: Spacing.small) {
                    failedBanner(listedAt)
                    list(snapshot)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("overview.nextUpCard")
    }

    private var title: String {
        String(localized: "Next up", comment: "kind:card-title · Overview")
    }

    private func loading(_ appName: String) -> some View {
        Card(padding: Spacing.large) {
            Text(title)
                .atlasTextStyle(.title3)
                .accessibilityAddTraits(.isHeader)
            Text(String(localized: "Reading \(appName) from Apple…", comment: "kind:loading · Next up"))
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
            SkeletonCard(height: nil, lines: 3)
                .accessibilityHidden(true)
        }
        .overviewNextUpTourTip()
    }

    @ViewBuilder
    private func list(_ snapshot: NextUpSnapshot) -> some View {
        if snapshot.isEmpty {
            Card(padding: Spacing.large) {
                EmptyStateView(
                    String(localized: "Nothing needs you", comment: "kind:empty-title · Next up"),
                    systemImage: "checkmark.circle", text: emptyText, size: .inline
                ) { EmptyView() }
                    .frame(maxWidth: .infinity)
            }
            .overviewNextUpTourTip()
        } else {
            NextUpList(title: title, summary: snapshot.summary, groups: snapshot.groups, footer: footer) { entry, isFirst in
                if isFirst {
                    NextUpEntryRow(entry: entry, isFirst: true, perform: perform)
                        .overviewNextUpTourTip()
                } else {
                    NextUpEntryRow(entry: entry, isFirst: false, perform: perform)
                }
            }
        }
    }

    /// "Apple didn’t answer. Next up shows the list from 14:32; try again
    /// in a minute."
    private func failedBanner(_ listedAt: Date) -> some View {
        let time = listedAt.formatted(date: .omitted, time: .shortened)
        return Banner(
            kind: .apiError,
            title: String(localized: "Apple didn’t answer.", comment: "kind:error · Next up"),
            message: String(localized: "Next up shows the list from \(time); try again in a minute.", comment: "kind:error · Next up"),
            isInline: true
        ) {
            Button(String(localized: "Try Again"), action: tryAgain)
                .secondaryButton()
        }
        .accessibilityIdentifier("nextUp.error")
    }
}
