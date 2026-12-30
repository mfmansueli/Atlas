//
//  PromotedPurchasesPage.swift
//  Atlas
//

import SwiftUI

/// Pricing → Promoted (board 110): the purchases people can buy from App
/// Store search and the app's page, in their order, with how the App Store
/// shows them beside the list. Every change waits in Review & Push.
struct PromotedPurchasesPage: View {
    @Bindable var viewModel: PricingViewModel
    @Bindable var model: PromotedPurchasesModel

    @State private var pageWidth: CGFloat?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                PricingHeader(viewModel: viewModel, isNarrow: !showsPreview)
                content
            }
            .padding(.horizontal, Spacing.xLarge)
            .padding(.vertical, Spacing.large)
            // The window's width decides what fits, never the other way round.
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .topLeading)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { pageWidth = $0 }
        .leavesChatRoom()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task { await model.loadIfNeeded() }
        // On screen, what the assistant drew is seen; again when the closed
        // window comes back.
        .onAppear { model.studio.watch(model.app.id) }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in model.studio.watch(model.app.id) }
        .onDisappear { model.studio.stopWatching(model.app.id) }
        // The code changed in the project: look at it again.
        .onChange(of: model.appChange?.phase) { Task { await model.lookAtProject(again: true) } }
        .sheet(item: $model.sheet) { sheet in
            switch sheet {
            case let .promote(owner): PromotePurchaseSheet(model: model, initial: owner)
            case let .edit(owner): EditPromotedPurchaseSheet(model: model, owner: owner)
            case let .stop(owner): StopPromotingSheet(model: model, owner: owner)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pricing.promoted")
    }

    private var showsPreview: Bool { (pageWidth ?? 0) >= Metrics.promotedPreviewMinPageWidth }

    @ViewBuilder
    private var content: some View {
        switch model.reading {
        case .loading:
            PromotedPurchasesSkeleton()
        case let .failed(copy):
            Card {
                ErrorCopyMessage(copy: copy)
                Button(String(localized: "Try Again", comment: "kind:button")) { Task { await model.load() } }
                    .secondaryButton()
                    .accessibilityIdentifier("pricing.promoted.tryAgain")
            }
            .accessibilityIdentifier("pricing.promoted.failed")
        case .loaded:
            loaded(model.list)
        }
    }

    private func loaded(_ list: PromotedPurchaseList) -> some View {
        HStack(alignment: .top, spacing: Spacing.large) {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                PromotedAppSupportNote(model: model, hasPurchases: !list.rows.isEmpty)
                PromotedPictureRunCards(model: model)
                ForEach(model.suggestions) { proposal in
                    PromotedSuggestionCard(proposal: proposal, model: model)
                }
                if list.rows.isEmpty {
                    empty
                } else {
                    PromotedPurchasesCard(list: list, model: model)
                    if !showsPreview { PromoteAnotherButton(model: model) }
                }
            }
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .topLeading)
            if showsPreview {
                PromotedStorePreviewView(preview: list.preview, app: model.app)
                    .frame(width: Metrics.promotedPreviewWidth)
            }
        }
    }

    private var empty: some View {
        Card {
            EmptyStateView(
                String(localized: "Nothing promoted yet", comment: "kind:empty-title · promoted purchases"),
                systemImage: "tag",
                text: String(
                    localized: "Show a purchase in App Store search and on \(model.app.name)’s page, so people can buy before opening the app.",
                    comment: "kind:empty-state · promoted purchases"
                ),
                size: .inline
            ) {
                Button(String(localized: "Promote a Purchase…", comment: "kind:button")) { model.sheet = .promote(nil) }
                    .primaryButton()
                    .accessibilityIdentifier("pricing.promoted.add")
            }
        }
        .accessibilityIdentifier("pricing.promoted.empty")
    }
}
