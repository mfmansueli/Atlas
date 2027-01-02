//
//  ExtrasReviewSection.swift
//  Atlas
//

import SwiftUI

/// One app's Autopilot extras in review, under its screenshots: one card
/// for the header and search results artwork with a row per language
/// ("Screenshots · German · Header and search: Header added, Search
/// results artwork replaced", board 94) and its files and checks, one for
/// the App Previews, “Test with Product Page Optimization…” beside the
/// artwork, and a Push button of their own (they go through the App Asset
/// Library, not with the screenshots).
struct ExtrasReviewSection: View {
    let plan: ExtrasReviewPlan
    let viewModel: ReviewPushViewModel

    @Environment(WorkspaceNavigator.self) private var navigator: WorkspaceNavigator?

    var extras: ExtrasPushController { viewModel.extras }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            heading
            if let reason = plan.blockedReason {
                Banner(
                    kind: .warning,
                    title: String(localized: "App Previews can’t be pushed yet.", comment: "kind:banner · Review & Push, over an app's Autopilot extras"),
                    message: reason
                )
                .padding(.horizontal, -Spacing.large)
                .accessibilityIdentifier("review.extras.blocked")
            }
            ForEach(plan.testProposals) { proposal in
                ProductPageTestProposalCard(proposal: proposal, plan: plan) {
                    viewModel.openProposedTest(plan, proposal: proposal)
                } onDismiss: {
                    Task { await viewModel.dismissTestProposal(plan, proposal: proposal) }
                }
            }
            if plan.showsArtworkCard {
                artworkCard
            }
            let previews = plan.items.filter { $0.artworkKind == nil }
            if !previews.isEmpty {
                card(title: String(localized: "App Previews"), items: previews, placements: [], identifier: "appPreview")
            }
            if let discarded = plan.discardedTitle {
                discardedNote(discarded)
            }
            if let error = extras.recordError {
                Text(error).font(.subheadline).foregroundStyle(Palette.err).padding(.horizontal, Spacing.small)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("review.extras.section.\(plan.appID)")
    }

    private var heading: some View {
        HStack(spacing: Spacing.small) {
            Text(String(localized: "\(plan.appName) · Header, search and App Preview").uppercased())
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.label2)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: Spacing.small)
            if viewModel.screenshots.canPushExtras {
                Button("Asset Library…") { viewModel.openAssetLibrary(plan) }
                    .controlSize(.regular)
                    .help(String(localized: "Lists \(plan.appName)’s files in App Store Connect so you can delete unused ones."))
                    .accessibilityIdentifier("review.extras.library.\(plan.appID)")
            }
            if !plan.items.isEmpty {
                Text(plan.countTitle).font(.subheadline).foregroundStyle(Palette.label2).monospacedDigit()
                let count = extras.checkedItems(in: plan).count
                Button(count == 1 ? String(localized: "Push 1 Extra") : String(localized: "Push \(count) Extras")) {
                    viewModel.pushExtras(plan)
                }
                .controlSize(.regular)
                .disabled(count == 0 || extras.isPushing || !viewModel.screenshots.canPushExtras)
                .help(String(localized: "Pushes each to its language’s page. Images with errors stay here."))
                .accessibilityIdentifier("review.extras.push.\(plan.appID)")
            }
        }
        .padding(.top, Spacing.xxSmall)
        .padding(.horizontal, Spacing.small)
    }

    private func card(title: String, items: [ExtrasReviewItem], placements: [ProductPageTestPlacement], identifier: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Spacing.small) {
                wholeCardCheck(items, title: title, identifier: identifier)
                Text(title).font(.callout.weight(.semibold))
                Spacer(minLength: Spacing.small)
                testButton(placements)
            }
            .padding(.horizontal, Spacing.medium)
            .padding(.vertical, Spacing.small)
            .background(Palette.fill1)
            if items.isEmpty {
                Text(plan.discardedCount > 0
                    ? String(localized: "Nothing waiting: discarded or already on App Store Connect.")
                    : String(localized: "On App Store Connect in every language."))
                    .font(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .padding(.horizontal, Spacing.medium)
                    .padding(.vertical, Spacing.small)
            } else {
                FlowLayout(alignment: .top, spacing: 10, lineSpacing: 10) {
                    ForEach(items) { item in
                        ExtrasReviewTile(item: item, extras: extras) { viewModel.openExtra(item, in: plan) }
                    }
                }
                .padding(.horizontal, Spacing.medium)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                findings(items, identifier: identifier)
            }
        }
        .background(Palette.raised)
        .clipShape(RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.banner, style: .continuous)
                .strokeBorder(Palette.separator, lineWidth: 0.5)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("review.extras.card.\(identifier)")
    }

    /// Includes or leaves out every language in the card at once; a dash
    /// when only some are in. Those an error keeps out don't count.
    @ViewBuilder
    func wholeCardCheck(_ items: [ExtrasReviewItem], title: String, identifier: String) -> some View {
        let pushable = items.filter { !$0.isBlocked }
        if !pushable.isEmpty {
            Toggle(sources: pushable.map(itemBinding), isOn: \.self) { EmptyView() }
                .toggleStyle(.checkbox)
                .labelsHidden()
                .disabled(extras.isPushing)
                .help(String(localized: "Include or leave out every language here"))
                .accessibilityLabel(Text("Include every \(title)"))
                .accessibilityIdentifier("review.extras.cardCheck.\(identifier)")
        }
    }

    private func itemBinding(_ item: ExtrasReviewItem) -> Binding<Bool> {
        Binding {
            extras.isChecked(item)
        } set: { isOn in
            extras.setChecked([item], to: isOn)
        }
    }

    /// "28 extras discarded: App Store Connect keeps what it has. Undo"
    private func discardedNote(_ text: String) -> some View {
        HStack(spacing: Spacing.xSmall) {
            Text(text)
                .accessibilityIdentifier("review.extras.discarded.\(plan.appID)")
            Button("Undo") {
                Task { await viewModel.undoExtrasDiscards(plan) }
            }
            .buttonStyle(.link)
            .accessibilityIdentifier("review.extras.undo.\(plan.appID)")
        }
        .font(.subheadline)
        .foregroundStyle(Palette.label2)
        .padding(.horizontal, Spacing.small)
    }

    /// Each finding's line, like a screenshot check's: errors (which keep
    /// that file out of the push) first, then advice.
    @ViewBuilder
    func findings(_ items: [ExtrasReviewItem], identifier: String) -> some View {
        let errors = items.flatMap { item in item.errors.map(\.text) + item.problems + (item.localizationID == nil ? [item.blockReason ?? ""] : []) }
        let warnings = items.flatMap { $0.warnings.map(\.text) }
        if !errors.isEmpty || !warnings.isEmpty {
            VStack(alignment: .leading, spacing: 3) {
                ForEach(Array(errors.enumerated()), id: \.offset) { _, line in
                    Label(line, systemImage: "exclamationmark.circle.fill")
                        .foregroundStyle(Palette.err)
                }
                ForEach(Array(warnings.enumerated()), id: \.offset) { _, line in
                    Label(line, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(Palette.label2)
                }
            }
            .font(.subheadline)
            .labelStyle(.titleAndIcon)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Spacing.medium)
            .padding(.bottom, Spacing.small)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("review.extras.findings.\(identifier)")
        }
    }

    /// The page's other test, of the icon, screenshots and App Previews
    /// (board 122), in Screenshots.
    @ViewBuilder
    var pageTestButton: some View {
        if let navigator, viewModel.screenshots.offersPageTest(for: plan.appID) {
            Button(String(localized: "Page Test…", comment: "kind:button · Review & Push, opens the page test in Screenshots")) {
                navigator.isReviewPresented = false
                navigator.open(.screenshots, intent: .showPageTest, appID: plan.appID)
            }
            .controlSize(.regular)
            .help(Text("Try another icon, screenshots or App Previews with some people", comment: "kind:tooltip · Screenshots, Page Test"))
            .accessibilityIdentifier("review.extras.pageTest.\(plan.appID)")
        }
    }

    /// One placement: a button; the 16:9 image is both, so a menu.
    @ViewBuilder
    func testButton(_ placements: [ProductPageTestPlacement]) -> some View {
        let title = String(localized: "Test with Product Page Optimization…")
        if placements.count == 1, let placement = placements.first {
            Button(title) { viewModel.openTest(plan, placement: placement) }
                .controlSize(.regular)
                .accessibilityIdentifier("review.extras.test.\(placement.rawValue)")
        } else if !placements.isEmpty {
            Menu(title) {
                ForEach(placements, id: \.self) { placement in
                    Button(placement.title) { viewModel.openTest(plan, placement: placement) }
                }
            }
            .menuStyle(.button)
            .controlSize(.regular)
            .fixedSize()
            .accessibilityIdentifier("review.extras.test.both")
        }
    }
}
