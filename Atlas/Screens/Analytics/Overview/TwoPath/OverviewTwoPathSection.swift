//
//  OverviewTwoPathSection.swift
//  Atlas
//

import SwiftUI

/// The top of Analytics → Overview (boards 95 and 96): the quiet line for
/// what's left out, "Is this you?", then the two paths to a download, By
/// source and Downloads per day, or their skeleton or empty state.
struct OverviewTwoPathSection: View {
    @Bindable var viewModel: AnalyticsViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            quietLine
            if let title = viewModel.recalculation.failureTitle {
                LeftOutFailureBanner(
                    title: title, message: viewModel.recalculation.failureMessage, details: viewModel.recalculation.failureDetails
                ) {
                    viewModel.retryLeavingOut()
                }
            }
            if let suspect = viewModel.ownTraffic, !viewModel.recalculation.isRecalculating {
                OwnTrafficCard(suspect: suspect, showsDetails: viewModel.opensLoopDetails) {
                    viewModel.leaveOut(suspect.territory)
                } onKeepIn: {
                    viewModel.keepIn(suspect.territory)
                }
            }
            content
        }
    }

    @ViewBuilder
    private var quietLine: some View {
        if let text = viewModel.recalculation.lineText {
            QuietFilterLine(text: text, actionTitle: String(localized: "Cancel", comment: "kind:button")) {
                viewModel.cancelLeavingOut()
            }
        } else if viewModel.dataset.hasLeftOut {
            QuietFilterLine(text: OwnTrafficSuspect.leftOutLine(viewModel.leftOutNames)) {
                viewModel.includeAllAgain()
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.recalculation.isRecalculating {
            TwoPathSkeletonCard(
                title: String(localized: "Recalculating…", comment: "kind:loading · Analytics own traffic"),
                spoken: viewModel.recalculation.lineText ?? ""
            )
        } else {
            switch viewModel.twoPathState {
            case .loading:
                TwoPathSkeletonCard(
                    title: String(localized: "Reading Apple’s reports…", comment: "kind:loading · Analytics two paths"),
                    spoken: String(localized: "Loading downloads by source", comment: "kind:accessibility-label · Analytics two paths")
                )
            case let .tooFew(appName, downloads):
                TwoPathEmptyCard(appName: appName, downloads: downloads)
            case let .ready(report):
                TwoPathFunnelCard(report: report, showsDetails: viewModel.opensLoopDetails)
                SourceTableCard(report: report)
                if report.days.count > 1 { DownloadsPerDayCard(report: report, shownDay: viewModel.opensChartDay) }
            case nil:
                EmptyView()
            }
        }
    }
}
