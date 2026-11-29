//
//  CatalogLoopSection.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// README-DS §18, the Loop (boards 95–102): the chart series and the
/// pending hatch, the blocker badge, verdicts, Next up's list and items,
/// the quiet filter line, number tiles, a grow plan's steps, the diff, the
/// next step and the found-file card in each state. The catalog's bar
/// switches them to dark, Increase Contrast and Reduce Motion.
struct CatalogLoopSection: View {
    var body: some View {
        CatalogSection(
            title: "Loop",
            note: "From something to do to “it’s live and it worked”: what README-DS §18 adds, drawn by the module."
        ) {
            VStack(alignment: .leading, spacing: Spacing.xLarge) {
                chartSeries
                badgesAndVerdicts
                nextUp
                QuietFilterLine(text: "Italy left out") {}
                tiles
                planSteps
                DiffSummary(files: Self.files)
                    .frame(maxWidth: Self.sampleWidth)
                NextStep(title: "Next: upload a build in Xcode", text: "Atlas watches for the build and follows it into Results.")
                    .frame(maxWidth: Self.sampleWidth)
                foundFiles
            }
        }
    }

    /// The width the list-like specimens are drawn at.
    private static let sampleWidth: CGFloat = 620

    private var chartSeries: some View {
        HStack(alignment: .bottom, spacing: Spacing.large) {
            ForEach(Array(Self.bars.enumerated()), id: \.offset) { index, height in
                VStack(spacing: 0) {
                    let isPending = ChartPendingHatch.pendingIndices(dayCount: Self.bars.count).contains(index)
                    RoundedRectangle(cornerRadius: Radius.flag, style: .continuous)
                        .fill(Palette.analyticsPage)
                        .frame(width: Spacing.large, height: height * 0.6)
                    Rectangle()
                        .fill(Palette.analyticsSearch)
                        .frame(width: Spacing.large, height: height * 0.4)
                        .overlay {
                            if isPending { Rectangle().fill(Palette.chartPending) }
                        }
                }
            }
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Label("Opened the page", systemImage: "square.fill").foregroundStyle(Palette.analyticsPage)
                Label("Got it from search results", systemImage: "square.fill").foregroundStyle(Palette.analyticsSearch)
                Label {
                    Text("Still arriving")
                } icon: {
                    Rectangle().fill(Palette.chartPending).frame(width: Spacing.small + Spacing.tiny, height: Spacing.small + Spacing.tiny)
                }
                .foregroundStyle(Palette.label2)
            }
            .atlasTextStyle(.subheadline)
        }
    }

    private static let bars: [CGFloat] = [60, 72, 54, 80, 66, 48, 36]

    private var badgesAndVerdicts: some View {
        FlowLayout(spacing: Spacing.small) {
            SuggestionBadge(count: 4, tone: .blocker)
            SuggestionBadge(count: 32)
            SuggestionBadge(count: 3, tone: .neutral)
            ForEach(Verdict.allCases, id: \.self) { verdict in
                VerdictPill(verdict: verdict, howSure: verdict == .better || verdict == .worse ? .fairlySure : nil)
            }
        }
    }

    private struct SampleItem: Identifiable {
        let id: Int
        let tone: NextUpLeadTone
        let symbol: String
        let title: String
        let why: String
        var pill: (text: String, style: PillStyle)?
    }

    private static let groups: [NextUpGroup<SampleItem>] = [
        NextUpGroup(title: "Blocks App Review", items: [
            SampleItem(
                id: 1, tone: .warn, symbol: "exclamationmark.triangle.fill", title: "1.2.2 can’t be submitted",
                why: "3 Age Rating questions and App Compliance have no answer yet.", pill: ("4 answers", .warning)
            ),
        ]),
        NextUpGroup(title: "Revenue", items: [
            SampleItem(
                id: 2, tone: .accent, symbol: "tag", title: "US price −60% waiting 6 days",
                why: "$4.99 → $1.99 has been in Review & Push since Nov 23."
            ),
        ]),
        NextUpGroup(title: "Reach", items: (3...9).map { index in
            SampleItem(id: index, tone: .ai, symbol: "sparkles", title: "pt-BR subtitle and keywords", why: "Suggested 4 days ago.")
        }),
    ]

    private var nextUp: some View {
        NextUpList(
            title: "Next up",
            summary: "9 things for Alba · the first one blocks App Review",
            groups: Self.groups,
            footer: "Ordered by impact: App Review, revenue, reach, polish."
        ) { item, isFirst in
            NextUpItem(lead: NextUpLead(tone: item.tone, systemImage: item.symbol), title: item.title, why: item.why) {
                if let pill = item.pill { Pill(text: pill.text, style: pill.style) }
            } action: {
                if isFirst {
                    Button("Answer…") {}.buttonStyle(.borderedProminent)
                } else {
                    Button("Review") {}.rowActionButton()
                }
            }
            .nextUpFocusRing(isFirst)
        }
        .frame(maxWidth: Self.sampleWidth)
    }

    private var tiles: some View {
        HStack(alignment: .top, spacing: Spacing.medium) {
            MetricTile(label: "Trial starts per download", value: "13.2%", hint: "412 of 3,120", verdict: .better, howSure: .sure)
            MetricTile(
                label: "Trial starts per download", value: "Under 1 in 10", hint: "0 of 24", verdict: .tooFew, howSure: .notVerySure,
                valueIsWords: true
            )
            MetricTile(label: "Paid per download", value: "5.4%", hint: "168 of 3,120")
        }
        .frame(maxWidth: Self.sampleWidth)
    }

    private var planSteps: some View {
        VStack(spacing: 0) {
            ForEach(Array(PlanStepState.allCases.enumerated()), id: \.offset) { index, state in
                if index > 0 { Divider() }
                PlanStep(
                    number: index + 1, title: "Show the free week in onboarding",
                    why: "0 of 24 downloads started a trial; onboarding never shows Premium.",
                    expected: "Expected: about 1 in 10 start a trial · check on 20 Dec", state: state
                ) {
                    if state == .suggested { Button("Accept") {}.rowActionButton() }
                    if state == .dismissed { Button("Undo") {}.plainButton() }
                }
            }
        }
        .padding(.horizontal, Spacing.medium)
        .suggestionSurface(isSettling: false, arrivalKey: "catalog.plan", arrivedAt: nil)
        .frame(maxWidth: Self.sampleWidth)
    }

    private static let files = [
        DiffFile(path: "Alba/Onboarding/OnboardingView.swift", added: 24, removed: 6),
        DiffFile(path: "Alba/Onboarding/FreeWeekCard.swift", added: 58, removed: 0, pill: "New"),
        DiffFile(path: "Alba/Resources/Localizable.xcstrings", added: 46, removed: 0, pill: "23 languages"),
    ]

    private var foundFiles: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            FoundFileCard(state: .found, title: "Found AuthKey_ABC123.p8 in Downloads", hint: "Key ID ABC123 · downloaded today at 10:12") {
                Button("Choose Another…") {}.plainButton()
                Button("Use It") {}.buttonStyle(.borderedProminent)
            }
            FoundFileCard(
                state: .used, title: "AuthKey_ABC123.p8 · Key ID ABC123", hint: "Copied into Atlas’s keychain. You can delete the download."
            ) {
                Button("Change") {}.plainButton()
            }
            FoundFileCard(state: .checking, title: "Checking the key with Apple…", hint: "Reading which apps it can see") { EmptyView() }
            FoundFileCard(state: .failed, title: "AuthKey_ABC123.p8 · Key ID ABC123", hint: "From Downloads") {
                Button("Choose Another…") {}.plainButton()
            }
            FoundFileCard(
                state: .missing, title: "No key file in Downloads", hint: "Make one in Users and Access → Integrations, then come back."
            ) {
                Button("Choose File…") {}.secondaryButton()
            }
        }
        .frame(maxWidth: Self.sampleWidth)
    }
}
#endif
