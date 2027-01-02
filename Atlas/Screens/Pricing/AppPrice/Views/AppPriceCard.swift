//
//  AppPriceCard.swift
//  Atlas
//

import SwiftUI

/// The app's own price on Pricing's Prices page: today's price in the base
/// country or region with its proceeds and Change Price…, or, for an app
/// without one, App Store Connect's "Set up a starting price" with Add
/// Pricing…. A price App Store Connect has for a later day has its own
/// line with Cancel; one waiting in Review & Push shows what it sets.
struct AppPriceCard: View {
    @Bindable var model: AppPriceAvailabilityModel
    /// As tall as Availability beside it, the link at the bottom.
    var fillsHeight = false

    var body: some View {
        AppSaleCard(
            title: String(localized: "App price"),
            caption: String(localized: "What \(model.app.name) costs to download."),
            figure: current?.formattedPrice,
            figureCaption: current.map { String(localized: "\(AppTerritory.name(of: $0.baseTerritoryID)) · base") },
            isQueued: model.queuedPrice != nil,
            fillsHeight: fillsHeight,
            identifier: "pricing.appPrice"
        ) {
            content
        }
    }

    private var current: AppCurrentPrice? {
        model.price.value?.current
    }

    @ViewBuilder
    private var content: some View {
        switch model.price {
        case .idle, .loading:
            // Grey blocks where the price goes (no spinner).
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                SkeletonBlock(width: 180)
                SkeletonBlock(width: 120)
            }
            .accessibilityElement()
            .accessibilityLabel(Text("Reading the price…"))
        case let .failed(message):
            InlineMessage.error(message)
            Button("Try Again") { Task { await model.loadPrice() } }
                .controlSize(.regular)
                .accessibilityIdentifier("pricing.appPrice.tryAgain")
        case let .loaded(state):
            loaded(state)
        }
    }

    @ViewBuilder
    private func loaded(_ state: AppPriceState) -> some View {
        if let queued = model.queuedPrice {
            AppSaleQueuedBox(
                text: String(localized: "Waiting in Review & Push: \(queued.newValue)."),
                problem: queued.blockedReason,
                identifier: "pricing.appPrice.queued",
                onChange: { model.isPriceSheetPresented = true },
                onDiscard: model.discardQueuedPrice
            )
        } else if let current = state.current {
            details(current)
        } else {
            Text("Set a starting price for \(model.app.name). Apple prices every other country automatically.")
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
            Button("Add Pricing…") { model.isPriceSheetPresented = true }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .accessibilityIdentifier("pricing.appPrice.add")
        }
    }

    @ViewBuilder
    private func details(_ current: AppCurrentPrice) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            if let point = current.point {
                Text(point.customerPrice == 0
                    ? String(localized: "Free in every country or region.")
                    : String(localized: "\(AppPriceText.proceeds(point.proceeds, currencyCode: current.currencyCode)) · Apple equalizes it everywhere else."))
                    .font(.subheadline)
                    .foregroundStyle(Palette.label2)
            }
            if !current.otherManualTerritoryIDs.isEmpty {
                Text(AppPriceText.setByHand(in: current.otherManualTerritoryIDs.count))
                    .font(.subheadline)
                    .foregroundStyle(Palette.label2)
            }
            ForEach(current.scheduledTerritoryIDs.prefix(Self.scheduledLines), id: \.self) { territoryID in
                scheduledLine(current, in: territoryID)
            }
            if current.scheduledTerritoryIDs.count > Self.scheduledLines {
                Text("\(current.scheduledTerritoryIDs.count - Self.scheduledLines) more scheduled in App Store Connect.", comment: "kind:label")
                    .font(.subheadline)
                    .foregroundStyle(Palette.label2)
            }
        }
        if fillsHeight {
            Spacer(minLength: 0)
        }
        HStack {
            Spacer()
            Button("Change Price…") { model.isPriceSheetPresented = true }
                .buttonStyle(.link)
                .controlSize(.regular)
                .accessibilityIdentifier("pricing.appPrice.change")
        }
    }

    /// How many countries or regions with a later price the card lists.
    private static let scheduledLines = 3

    /// "$3.99 from Feb 1", with Cancel, as Prices by Country shows one.
    private func scheduledLine(_ current: AppCurrentPrice, in territoryID: String) -> some View {
        let scheduled = current.scheduledText(in: territoryID) ?? ""
        let text = territoryID == current.baseTerritoryID ? scheduled : "\(AppTerritory.name(of: territoryID)) · \(scheduled)"
        return HStack(spacing: Spacing.xSmall) {
            Text(text)
                .font(.subheadline)
                .foregroundStyle(Palette.label2)
                .monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
                .help(Text("Scheduled in App Store Connect", comment: "kind:tooltip"))
                .accessibilityIdentifier("pricing.appPrice.scheduled.\(territoryID)")
            Spacer(minLength: Spacing.xxSmall)
            Button(String(localized: "Cancel", comment: "kind:button")) { model.cancelScheduledPrice(in: territoryID) }
                .plainButton()
                .accessibilityLabel(Text("Cancel \(scheduled) in \(AppTerritory.name(of: territoryID))", comment: "kind:accessibility-label"))
                .accessibilityIdentifier("pricing.appPrice.cancelScheduled.\(territoryID)")
        }
    }
}
