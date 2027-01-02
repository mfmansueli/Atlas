//
//  PageTestSetupContent.swift
//  Atlas
//

import SwiftUI

/// Preparing a test (te-set, te-icon): the versions, who sees them and for
/// how long, then Save for Later or Submit the Test….
struct PageTestSetupContent: View {
    let model: PageTestModel
    let isCompact: Bool

    var body: some View {
        PageTestCardGrid(model: model, isCompact: isCompact) { card in
            if let version = model.draft.versions.first(where: { $0.id.uuidString == card.id }) { buttons(of: version) }
        }
        rows
        footer
    }

    /// Edit… and Remove; for an icon the app hasn't, the two ways out.
    @ViewBuilder
    private func buttons(of version: PageTestVersionDraft) -> some View {
        let title = model.draft.title(of: version)
        if case .iconMissing? = model.problem(of: version) {
            Button(String(localized: "Add It to the App…", comment: "kind:button · page test, an icon the app doesn’t have")) {
                if let request = model.addIconRequest(for: version) { ChangeAppStore.shared.present(request) }
            }
            .buttonStyle(.bordered)
            .accessibilityHint(Text("Your assistant adds the icon of \(title) to the app’s code", comment: "kind:hint · page test"))
            .accessibilityIdentifier("pageTest.icon.add")
            Button(String(localized: "Use the Icon You Have", comment: "kind:button · page test, instead of an icon the app doesn’t have")) {
                model.useOwnIcon(in: version)
            }
            .buttonStyle(.bordered)
            .accessibilityHint(Text("\(title) shows the app’s icon", comment: "kind:hint · page test"))
            .accessibilityIdentifier("pageTest.icon.keep")
        } else {
            Button(String(localized: "Edit…", comment: "kind:button")) { model.sheet = .version(version.id) }
                .buttonStyle(.bordered)
                .accessibilityLabel(Text("Edit \(title)", comment: "kind:accessibility-label · page test"))
                .accessibilityIdentifier("pageTest.edit.\(title.suffix(1))")
            Button(String(localized: "Remove", comment: "kind:button")) { model.remove(version) }
                .plainButton()
                .accessibilityLabel(Text("Remove \(title)", comment: "kind:accessibility-label · page test"))
                .accessibilityIdentifier("pageTest.remove.\(title.suffix(1))")
        }
    }

    private var rows: some View {
        Card(padding: 0) {
            VStack(spacing: 0) {
                PageTestRow(
                    title: String(localized: "Add a version", comment: "kind:label · page test"),
                    detail: model.draft.takesAnother
                        ? String(localized: "Up to 3, besides your page now", comment: "kind:description · page test")
                        : String(localized: "You have 3, the most Apple allows", comment: "kind:description · page test")
                ) {
                    Button { model.sheet = .version(nil) } label: {
                        Label(String(localized: "Add Version…", comment: "kind:button · page test"), systemImage: "plus")
                    }
                    .buttonStyle(.bordered)
                    .disabled(!model.draft.takesAnother || model.snapshot?.liveVersion == nil)
                    .accessibilityIdentifier("pageTest.addVersion")
                }
                PageTestRow(title: String(localized: "People in the test", comment: "kind:label · page test"), detail: model.peopleText) {
                    Button(String(localized: "Change…", comment: "kind:button")) { model.sheet = .people }
                        .buttonStyle(.bordered)
                        .accessibilityLabel(Text("Change the people in the test", comment: "kind:accessibility-label · page test"))
                        .accessibilityIdentifier("pageTest.people.change")
                }
                PageTestRow(
                    title: String(localized: "How long", comment: "kind:label · page test"),
                    detail: String(localized: "Up to 90 days. You can stop it any day.", comment: "kind:description · page test"), isLast: true
                )
            }
        }
    }

    private var footer: some View {
        WrappingRow(spacing: Spacing.small) {
            Text(model.footer)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .growsInRow(minWidth: Metrics.pageTestTextMinWidth)
                .accessibilityIdentifier("pageTest.footer")
            HStack(spacing: Spacing.small) {
                Button(String(localized: "Save for Later", comment: "kind:button · page test")) { model.saveForLater() }
                    .secondaryButton()
                    .disabled(model.draft.isEmpty)
                    .accessibilityIdentifier("pageTest.save")
                Button(String(localized: "Submit the Test…", comment: "kind:button · page test")) { model.sheet = .submit }
                    .primaryButton()
                    .disabled(!model.problems.isEmpty)
                    .accessibilityHint(Text(model.problems.first?.footer ?? ""))
                    .accessibilityIdentifier("pageTest.submit")
            }
        }
    }
}
