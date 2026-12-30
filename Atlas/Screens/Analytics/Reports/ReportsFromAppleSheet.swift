//
//  ReportsFromAppleSheet.swift
//  Atlas
//

import SwiftUI

/// Reports from Apple: every report Analytics reads for the app, what it
/// adds, and where it stands (ready through a day, sent empty, or asked).
struct ReportsFromAppleSheet: View {
    @Bindable var viewModel: AnalyticsViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            Text("Reports from Apple").font(.title2.weight(.semibold))
            Text("Made daily for \(viewModel.app.name). “A sample” counts only people who share analytics.")
                .foregroundStyle(Palette.label2)
                .lineLimit(3)
            AnalyticsBox {
                AnalyticsColumns(titles: [String(localized: "Report"), String(localized: "Status")], widths: [240])
                ForEach(rows, id: \.title) { row in
                    Divider()
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(row.title).font(.callout.weight(.medium))
                            Text(row.adds).font(.subheadline).foregroundStyle(Palette.label2).lineLimit(2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Text(row.status)
                            .font(.callout)
                            .foregroundStyle(row.isReady ? Palette.label : Palette.label2)
                            .multilineTextAlignment(.trailing)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(width: 240, alignment: .trailing)
                            .help(row.detail ?? "")
                    }
                    .padding(.horizontal, Spacing.medium)
                    .padding(.vertical, Spacing.xSmall)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("analytics.reports.row.\(row.id)")
                }
            }
            if let error = viewModel.store.reportsError {
                InlineMessage.warning(error)
            }
            HStack {
                if viewModel.activity.isLoading {
                    Text(LoadingCopy.analyticsCheck.line ?? LoadingCopy.analyticsCheck.spoken)
                        .font(.subheadline)
                        .foregroundStyle(Palette.label2)
                        .accessibilityIdentifier("analytics.reports.checking")
                }
                Spacer()
                Button("Check Now") {
                    // The sample's answer is a toast of the window under it.
                    if SampleStage.isOpen { dismiss() }
                    Task { await viewModel.refresh(force: true) }
                }
                .disabled(viewModel.activity.isLoading)
                .accessibilityIdentifier("analytics.reports.checkNow")
                Button("Done") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(Spacing.xLarge)
        .frame(width: 640)
        .accessibilityIdentifier("analytics.reports")
    }

    private struct Row {
        var id: String
        var title: String
        var adds: String
        var status: String
        /// Apple's rule behind the status, on hover.
        var detail: String?
        var isReady: Bool
    }

    private static var partialText: String {
        String(localized: "older days partial", comment: "kind:status · Reports from Apple, days read before Atlas counted everyone")
    }

    /// Which days miss the small groups. They're replaced when a check
    /// still finds their full files.
    private static func partialDetail(_ days: [AnalyticsDay]) -> String? {
        guard let first = days.first, let last = days.last else { return nil }
        return String(
            localized: "\(AnalyticsText.day(first.date)) to \(AnalyticsText.day(last.date)) leave out groups under 5 people. Atlas replaces them if Apple still has the full files.",
            comment: "kind:tooltip · Reports from Apple"
        )
    }

    private var rows: [Row] {
        let through = viewModel.dataset.through
        var rows = [
            Row(
                id: "engagement", title: String(localized: "App Store Discovery and Engagement", comment: "kind:sheet-title"),
                adds: String(localized: "Impressions and page views, by source, page and territory"),
                status: through.map { String(localized: "Ready · through \(AnalyticsText.day($0.date))") } ?? String(localized: "Asked"), isReady: through != nil
            ),
        ]
        for kind in AppleReportKind.allCases {
            let status = viewModel.reportStatus(kind)
            let partial = viewModel.reports.detailedOnlyDays(kind)
            // Nobody asked Apple for a report the sample doesn't have.
            let isInSample = SampleStage.isOpen && !status.isReady
            rows.append(Row(
                id: kind.rawValue, title: kind.title, adds: kind.adds,
                status: isInSample ? SampleText.partOfSample : status.text(for: kind) + (partial.isEmpty ? "" : " · " + Self.partialText),
                detail: isInSample ? nil : status.detail ?? Self.partialDetail(partial), isReady: status.isReady || isInSample
            ))
        }
        return rows
    }
}
