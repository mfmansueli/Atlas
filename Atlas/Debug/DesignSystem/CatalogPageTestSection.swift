//
//  CatalogPageTestSection.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The page test's cards, note and rows (README-DS §38, board 122): the
/// page now, a version, and one that can't start.
struct CatalogPageTestSection: View {
    @State private var model = PageTestModel(app: SampleApps.lumen, services: SamplePageTestServices())

    var body: some View {
        CatalogSection(
            title: "Page tests",
            note: """
            The page now beside up to three versions, each with its share, its pictures and what's new. Results are only in App \
            Store Connect, so nothing says which one does better. A version that can't start has the error edge, one sentence and two ways out.
            """
        ) {
            VStack(alignment: .leading, spacing: Spacing.large) {
                PageTestNote(title: "Results are only in App Store Connect", detail: "Apple doesn’t give them to other apps.") {
                    Button("Open Results") {}
                        .buttonStyle(.bordered)
                }
                AdaptiveGridLayout(minimumWidth: Metrics.pageTestCardMinWidth, spacing: Metrics.pageTestCardGap, fillsRow: true) {
                    PageTestVersionCard(card: now, model: model, isCompact: false) { EmptyView() }
                    PageTestVersionCard(card: version, model: model, isCompact: false) {
                        Button("Edit…") {}
                            .buttonStyle(.bordered)
                    }
                    PageTestVersionCard(card: refused, model: model, isCompact: false) {
                        Button("Add It to the App…") {}
                            .buttonStyle(.bordered)
                        Button("Use the Icon You Have") {}
                            .buttonStyle(.bordered)
                    }
                }
                Card(padding: 0) {
                    PageTestRow(title: "People in the test", detail: "Half of the people who open the page", isLast: true) {
                        Button("Change…") {}
                            .buttonStyle(.bordered)
                    }
                }
            }
            .frame(maxWidth: Metrics.templateLookWidth)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("designSystem.catalog.pageTest")
    }

    private var now: PageTestCard {
        PageTestCard(id: "page", title: "Your page now", share: 50, caption: "People who aren’t in the test see it too.", isPageNow: true)
    }

    private var version: PageTestCard {
        PageTestCard(
            id: "a", title: "Version A", share: 25, caption: "New screenshots and icon", icon: .named(SamplePageTestData.warmIcon, template: nil)
        )
    }

    private var refused: PageTestCard {
        PageTestCard(
            id: "b", title: "Version B", share: 25, caption: "New icon", icon: .named(SamplePageTestData.nightIcon, template: nil),
            problem: "This icon isn’t in build 204, the one on the App Store."
        )
    }
}
#endif
