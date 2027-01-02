//
//  AnalyticsView.swift
//  Atlas
//

import SwiftUI

/// The Analytics section (README-DS §16, board 92), laid out as App
/// Information (board 88): the section's sentence over the range and
/// "Data through Nov 9", the period and the settings gear on the right;
/// under them the strip of view cards (only once there is data), one
/// notice at most, then the open view. Before the first reports the page
/// says what Analytics is doing instead.
struct AnalyticsView: View {
    @Bindable var viewModel: AnalyticsViewModel
    /// Changes of a finding's area waiting in Review & Push.
    var waitingCount: (AnalyticsFinding) -> Int = { _ in 0 }
    /// Follows an action to its section, with what the bar there says.
    var onAct: (FindingAction, String) -> Void = { _, _ in }
    /// Stability's banner buttons: the version's card and its phased
    /// release.
    var stabilityRelease: StabilityReleaseActions = .none
    /// Reads the Overview's Rating number (the App Store's average and the
    /// current version's reviews); nil leaves it out of reach.
    var loadRating: (@MainActor () async -> OverviewRating?)?
    /// Rating's blue line: Ratings & Reviews.
    var onOpenReviews: () -> Void = {}

    @Environment(\.appStoreConnectKeyKind) private var keyKind
    @State private var rating: OverviewRating?
    @State private var isRatingLoading = true

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            header
            if viewModel.availability.showsStrip {
                AnalyticsTabStrip(viewModel: viewModel)
            }
            // With an own key, Subscriptions says who has the sales.
            if let notice = viewModel.notice, keyKind.canReadSales || !notice.isAboutSalesAccess {
                AnalyticsNoticeBanner(
                    notice: notice, appName: viewModel.app.name, now: viewModel.store.now(), isChecking: viewModel.activity.isLoading
                ) { action in
                    Task { await viewModel.handle(action) }
                }
            }
            content
        }
        .padding(.horizontal, Spacing.xLarge)
        .padding(.top, Spacing.small)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Palette.content)
        .overlay(alignment: .bottom) {
            if let toast = viewModel.toast {
                ActionToast(message: toast, onUndo: viewModel.undoToast, onDismiss: viewModel.dismissToast)
                    .padding(.bottom, Spacing.large)
            }
        }
        .sheet(isPresented: $viewModel.isReportsPresented) {
            ReportsFromAppleSheet(viewModel: viewModel)
        }
        .task(id: viewModel.app.id) {
            guard let loadRating else {
                isRatingLoading = false
                return
            }
            rating = await loadRating()
            isRatingLoading = false
            // The App Store answers for a few countries a minute.
            for _ in 0..<RatingsSummary.followUps where (rating?.missingCount ?? 0) > 0 {
                showTerritories()
                guard await StoreRatingPace.nextMinute() else { return }
                rating = await loadRating()
            }
            showTerritories()
        }
    }

    /// "Is this you?" reads where the ratings come from.
    private func showTerritories() {
        if let territories = rating?.territories, !territories.counts.isEmpty { viewModel.territoryRatings = territories }
    }

    private var subtitle: String {
        viewModel.tab == .links
            ? String(localized: "Which places bring people to \(viewModel.app.name).", comment: "kind:description · Analytics, Links")
            : String(localized: "How \(viewModel.app.name) is doing, and where people drop off before paying.", comment: "kind:description · Analytics")
    }

    private var header: some View {
        SectionHeader(
            subtitle: subtitle
        ) {
            if let funnel = viewModel.funnel, viewModel.availability.showsStrip {
                // On two lines in a narrow window, rather than cut.
                FlowLayout(spacing: Spacing.small, lineSpacing: Spacing.xxSmall) {
                    Text(funnel.rangeText)
                        .atlasTextStyle(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(Palette.label2)
                        .lineLimit(1)
                    Button {
                        viewModel.isReportsPresented = true
                    } label: {
                        Text("Data through \(AnalyticsText.day(funnel.period.last.date))", comment: "kind:status · Analytics header")
                            .atlasTextStyle(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(viewModel.staleDays == nil ? Palette.label2 : Palette.warn)
                            .lineLimit(1)
                    }
                    .buttonStyle(.plain)
                    .help(Text("Shows each Apple report and its status.", comment: "kind:tooltip"))
                    .accessibilityIdentifier("analytics.dataThrough")
                    if let status = viewModel.periodStatusText {
                        Text(verbatim: "· \(status)")
                            .atlasTextStyle(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(Palette.label2)
                            .lineLimit(1)
                            .accessibilityLabel(Text(status))
                            .accessibilityIdentifier("analytics.periodStatus")
                    }
                }
            }
        } trailing: {
            if viewModel.availability.showsStrip, viewModel.funnel != nil, !viewModel.availability.isNewApp {
                Picker(String(localized: "Period", comment: "kind:label"), selection: $viewModel.days) {
                    ForEach([7, 28, 90], id: \.self) { days in
                        Text("\(days) days", comment: "kind:segment · Analytics period").tag(days)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                .accessibilityIdentifier("analytics.period")
            }
            Button {
                viewModel.openSettings()
            } label: {
                Image(systemName: "gearshape")
            }
            .buttonStyle(.borderless)
            .help(Text("Analytics Settings", comment: "kind:tooltip"))
            .accessibilityLabel(Text("Analytics Settings", comment: "kind:button"))
            .accessibilityIdentifier("analytics.settingsButton")
        }
    }

    /// A finding's button: marks it acted on, then follows it. A fix in the
    /// app's own code opens Change the App… (board 100): Claude Code makes
    /// it on a branch of the app's project.
    private func act(_ finding: AnalyticsFinding, _ action: FindingAction) {
        viewModel.markActed(finding)
        if action == .appCode {
            ChangeAppStore.shared.present(.finding(finding, app: viewModel.app))
            return
        }
        onAct(action, finding.title)
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.availability.isBlocking {
            AnalyticsSetupContent(viewModel: viewModel)
        } else if viewModel.tab == .links {
            // The links don't need the funnel: they show without numbers.
            AnalyticsLinksView(viewModel: viewModel)
        } else if let funnel = viewModel.funnel {
            switch viewModel.tab {
            case .overview:
                AnalyticsOverviewView(
                    viewModel: viewModel, report: funnel, rating: rating, isRatingLoading: isRatingLoading, onOpenReviews: onOpenReviews
                ) { finding, action in
                    act(finding, action)
                }
            case .breakDown:
                AnalyticsBreakDownView(viewModel: viewModel, onAct: onAct)
            case .links:
                EmptyView()
            case .whatToTry:
                AnalyticsWhatToTryView(viewModel: viewModel, waitingCount: waitingCount) { finding, action in
                    act(finding, action)
                }
            case .afterChanges:
                AnalyticsAfterChangesView(viewModel: viewModel) {
                    onAct(.pricing(territory: nil), String(localized: "Price results are in Pricing → Results, per territory."))
                }
            case .subscriptions:
                AnalyticsSubscriptionsView(viewModel: viewModel, onAct: onAct)
            case .stability:
                AnalyticsStabilityView(viewModel: viewModel, release: stabilityRelease)
            }
        }
    }
}
