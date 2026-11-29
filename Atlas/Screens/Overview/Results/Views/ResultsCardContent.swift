//
//  ResultsCardContent.swift
//  Atlas
//

import SwiftUI

/// Results on the Overview (README-DS §18.4, board 98): “Did it work?” —
/// each pushed change read for 28 days from the day it went live, at most
/// 6 before Show N More. Loading is a grey skeleton; empty says what
/// starts it; when today's numbers didn't come, the last rows stay under
/// one line that says from which day.
struct ResultsCardContent: View {
    let state: ResultsCardState
    var actions = ResultRowActions()
    var tryAgain: () -> Void = {}

    @State private var showsErrorDetails = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            switch state {
            case .loading:
                loading
            case let .ready(entries):
                list(entries)
            case let .failed(entries, shownDay, details):
                failedBanner(shownDay: shownDay, details: details)
                list(entries)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("overview.results")
    }

    private var title: String { String(localized: "Results", comment: "kind:card-title · Overview") }

    private var summary: String {
        String(localized: "Did it work? Each change is read for 28 days after it goes live.", comment: "kind:section-summary · Results")
    }

    private var loading: some View {
        Card(padding: Spacing.large) {
            Text(title)
                .atlasTextStyle(.title3)
                .accessibilityAddTraits(.isHeader)
            Text(String(localized: "Reading Apple’s reports…", comment: "kind:loading · Results"))
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
            SkeletonCard(height: nil, lines: 2)
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private func list(_ entries: [ResultEntry]) -> some View {
        if entries.isEmpty {
            Card(padding: Spacing.large) {
                Text(title)
                    .atlasTextStyle(.title3)
                    .accessibilityAddTraits(.isHeader)
                EmptyStateView(
                    String(localized: "No results yet", comment: "kind:empty-title · Results"),
                    systemImage: "chart.line.uptrend.xyaxis",
                    text: String(localized: "Push a change and Atlas reads how it does for 28 days after it goes live.", comment: "kind:empty-text · Results"),
                    size: .inline
                ) { EmptyView() }
                    .frame(maxWidth: .infinity)
            }
        } else {
            NextUpList(title: title, summary: summary, groups: [NextUpGroup(title: nil, items: entries)]) { entry, _ in
                ResultRow(entry: entry, actions: actions)
            }
        }
    }

    /// "Couldn’t read today’s numbers. Results show Nov 27; Atlas tries
    /// again in an hour."
    private func failedBanner(shownDay: Date, details: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Banner(
                kind: .apiError,
                title: String(localized: "Couldn’t read today’s numbers.", comment: "kind:error · Results"),
                message: String(
                    localized: "Results show \(ResultReading.dayText(shownDay)); Atlas tries again in an hour.", comment: "kind:error · Results"
                ),
                isInline: true
            ) {
                Button(showsErrorDetails ? String(localized: "Hide Details") : String(localized: "Show Details")) {
                    showsErrorDetails.toggle()
                }
                .plainButton()
                Button(String(localized: "Try Again"), action: tryAgain)
                    .secondaryButton()
            }
            if showsErrorDetails {
                Text(details)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .textSelection(.enabled)
            }
        }
        .accessibilityIdentifier("results.error")
    }
}
