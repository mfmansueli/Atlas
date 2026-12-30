//
//  AfterDownloadBox.swift
//  Atlas
//

import SwiftUI

/// Under the funnel: whether people keep the app and come back, from the
/// ones who share analytics. Installs, widgets and the page on the web lead
/// to no decision here; the assistants' tools have them.
struct AfterDownloadBox: View {
    let numbers: AfterDownloadNumbers

    var body: some View {
        AnalyticsBox(title: String(localized: "After the download"), trailing: String(localized: "a sample")) {
            AdaptiveGridLayout(minimumWidth: 110, spacing: Spacing.medium) {
                figure(String(localized: "Deleted in 30 days"), numbers.deletedWithin30.text)
                figure(
                    String(localized: "Sessions a day used", comment: "kind:label · Analytics: sessions on a day the app is opened"),
                    numbers.sessionsPerActiveDay.map { $0.formatted(.number.precision(.fractionLength(1))) } ?? "—"
                )
            }
            .padding(.horizontal, Spacing.medium)
            Text("From people who share analytics with developers.")
                .font(.subheadline).foregroundStyle(Palette.label2)
                .padding(.horizontal, Spacing.medium)
        }
        .accessibilityIdentifier("analytics.funnel.afterDownload")
    }

    private func figure(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(label).font(.subheadline).foregroundStyle(Palette.label2).lineLimit(1)
            Text(value).font(.title3.weight(.semibold)).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}
