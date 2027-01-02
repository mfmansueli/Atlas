//
//  PageTestSubmitSheet.swift
//  Atlas
//

import SwiftUI

/// Submit the Test… (not drawn): its name, then what happens, who sees it,
/// when, and how to undo it. Then how making it goes, step by step.
struct PageTestSubmitSheet: View {
    let model: PageTestModel
    @State private var name: String

    init(model: PageTestModel) {
        self.model = model
        _name = State(initialValue: model.suggestedName)
    }

    private var isRunning: Bool { model.run?.isRunning == true }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            Text("Submit this page test?", comment: "kind:sheet-title · page test")
                .atlasTextStyle(.title3)
                .accessibilityAddTraits(.isHeader)
            if let run = model.run, run.isRunning {
                progress(run)
            } else {
                question
            }
            if let problem = model.run?.outcome?.problem {
                ErrorCopyMessage(copy: problem)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("pageTest.submit.problem")
            }
            buttons
        }
        .padding(Spacing.xLarge)
        .frame(width: Metrics.pageTestSheetWidth)
        .interactiveDismissDisabled(isRunning)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pageTest.submitSheet")
    }

    private var question: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                TextField(String(localized: "Name of the test", comment: "kind:label · page test"), text: $name)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("pageTest.submit.name")
                Text("Only you see it, here and in App Store Connect.", comment: "kind:caption · page test, under its name")
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
            }
            PageTestSheetGroup(title: String(localized: "What happens", comment: "kind:section-title · page test")) {
                PageTestSheetLine(symbol: "square.on.square", title: versions, detail: shares, isLast: false)
                PageTestSheetLine(
                    symbol: "iphone", title: String(localized: "Only on iPhone and iPad", comment: "kind:label · page test"),
                    detail: String(localized: "People see it \(PageTestModel.languagesText(model.languages.count)).", comment: "kind:description · page test; “People see it in all 12 languages.”"),
                    isLast: false
                )
                PageTestSheetLine(
                    symbol: "clock", title: String(localized: "It starts after App Review", comment: "kind:label · page test"),
                    detail: String(localized: "It goes with your next submission. You start it once it’s approved.", comment: "kind:description · page test"),
                    isLast: false
                )
                PageTestSheetLine(
                    symbol: "arrow.uturn.backward", tint: Palette.label2,
                    title: String(localized: "You can stop it any day", comment: "kind:label · page test"),
                    detail: String(localized: "Everyone goes back to your page now.", comment: "kind:description · page test")
                )
            }
        }
    }

    private var versions: String {
        let count = model.draft.versions.count
        return count == 1
            ? String(localized: "1 version of your page", comment: "kind:label · page test")
            : String(localized: "\(count) versions of your page", comment: "kind:label · page test")
    }

    private var shares: String {
        let share = PageTestShare(traffic: model.draft.trafficProportion, versions: model.draft.versions.count)
        let each = PageTestShare.text(share.version), now = PageTestShare.text(share.page)
        return String(
            localized: "\(each) of people see each one. \(now) see your page now.", comment: "kind:description · page test; “25% of people see each one.”"
        )
    }

    private func progress(_ run: PageTestRun) -> some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            ProgressView(value: run.fraction)
                .accessibilityLabel(Text("Making the test", comment: "kind:accessibility-label · page test"))
            Text(run.step?.title ?? "")
                .atlasTextStyle(.callout)
            Text(run.calls.pauseText ?? run.step?.detail ?? " ")
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
            Text("Stopping deletes what was made. Your versions stay on this Mac.", comment: "kind:safety-line · page test")
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pageTest.submit.progress")
    }

    private var buttons: some View {
        HStack(spacing: Spacing.small) {
            Spacer(minLength: 0)
            if let run = model.run, run.isRunning {
                Button(String(localized: "Stop", comment: "kind:button")) { run.cancel() }
                    .secondaryButton()
                    .keyboardShortcut(.cancelAction)
                    .disabled(run.step == .removingDraft)
                    .accessibilityIdentifier("pageTest.submit.stop")
            } else {
                Button(String(localized: "Cancel", comment: "kind:button")) { model.closeSheet() }
                    .secondaryButton()
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("pageTest.submit.cancel")
                Button(
                    model.run?.outcome == nil
                        ? String(localized: "Submit the Test", comment: "kind:button · page test")
                        : String(localized: "Try Again", comment: "kind:button")
                ) { model.submit(named: name) }
                    .primaryButton(isDefault: true)
                    .disabled(!model.problems.isEmpty || model.stage.test != nil)
                    .accessibilityIdentifier("pageTest.submit.confirm")
            }
        }
    }
}
