//
//  PricingResultsPage.swift
//  Atlas
//

import SwiftUI

/// Pricing → Results (board 101): Prices · Retention · Results, then the
/// trials card and before and after each offer or price change; a grey
/// skeleton while Apple's reports are read, "No offer to read yet", or a
/// key that can't read sales as a banner above the changes.
struct PricingResultsPage: View {
    @Bindable var viewModel: PricingViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                PricingHeader(viewModel: viewModel)
                content
            }
            .padding(.horizontal, Spacing.xLarge)
            .padding(.vertical, Spacing.large)
        }
        .safeAreaInset(edge: .top, spacing: 0) { banner }
        .leavesChatRoom()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Again whenever a push or Review & Push drops the reading.
        // Not a task(id:): the reading's start changes that id, which would
        // cancel the reading and show it as failed.
        .onChange(of: viewModel.offerResults == nil, initial: true) { Task { await viewModel.loadOfferResults() } }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pricing.offerResults")
    }

    @ViewBuilder
    private var content: some View {
        if let model = viewModel.offerResults {
            switch model.state {
            case .loading:
                OfferResultsSkeleton()
            case let .failed(copy):
                failure(copy)
            case let .loaded(outcome):
                loaded(outcome, model: model)
            }
        } else {
            OfferResultsSkeleton()
        }
    }

    @ViewBuilder
    private func loaded(_ outcome: OfferResultsOutcome, model: OfferResultsModel) -> some View {
        switch outcome {
        case .empty:
            OfferResultsEmptyCard(kind: .noOffer)
        case .needsData:
            OfferResultsEmptyCard(kind: .needsData)
        case let .cantReadSales(report, _):
            if !report.rows.isEmpty { OfferChangesCard(model: model, report: report) }
        case let .ready(report):
            if let trials = report.trials { TrialsCard(summary: trials) }
            if !report.rows.isEmpty { OfferChangesCard(model: model, report: report) }
        }
    }

    /// A key whose role can't read sales (403), above everything.
    @ViewBuilder
    private var banner: some View {
        if case let .loaded(.cantReadSales(_, copy)) = viewModel.offerResults?.state {
            OfferSalesBanner(copy: copy)
        }
    }

    private func failure(_ copy: AppleErrorCopy) -> some View {
        Card {
            ErrorCopyMessage(copy: copy)
            Button("Try Again") {
                Task { await viewModel.reloadOfferResults() }
            }
            .accessibilityIdentifier("pricing.offerResults.tryAgain")
        }
        .accessibilityIdentifier("pricing.offerResults.failed")
    }
}
