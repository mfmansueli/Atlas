//
//  PageTestWaitingContent.swift
//  Atlas
//

import SwiftUI

/// A test at Apple that isn't running: a draft, with App Review, approved
/// or refused, made here or in App Store Connect.
struct PageTestWaitingContent: View {
    let model: PageTestModel
    let test: PageTestAtApple
    let isCompact: Bool

    @Environment(WorkspaceNavigator.self) private var navigator: WorkspaceNavigator?
    @Environment(\.openURL) private var openURL

    private var needsReview: Bool { test.experiment.reviewRequired != false }
    private var canStart: Bool { test.isApproved || (test.experiment.isDraft && !needsReview) }

    var body: some View {
        PageTestCardGrid(model: model, isCompact: isCompact)
        Card(padding: 0) {
            VStack(spacing: 0) {
                PageTestRow(title: String(localized: "People in the test", comment: "kind:label · page test"), detail: people)
                PageTestRow(
                    title: String(localized: "How long", comment: "kind:label · page test"),
                    detail: String(localized: "Up to 90 days. You can stop it any day.", comment: "kind:description · page test"), isLast: true
                )
            }
        }
        WrappingRow(spacing: Spacing.small) {
            Text("Apple allows one test at a time.", comment: "kind:description · page test")
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .growsInRow(minWidth: Metrics.pageTestTextMinWidth)
            HStack(spacing: Spacing.small) { buttons }
                .disabled(model.isActing)
        }
    }

    private var people: String {
        String(
            localized: "\(PageTestShare.text(Double(test.experiment.trafficProportion ?? 0))) of the people who open the page",
            comment: "kind:description · page test at Apple; “50% of the people who open the page”"
        )
    }

    @ViewBuilder
    private var buttons: some View {
        if test.experiment.isDraft {
            Button(String(localized: "Delete Test…", comment: "kind:button · page test")) { model.sheet = .confirm(.delete) }
                .secondaryButton()
                .accessibilityIdentifier("pageTest.delete")
        }
        if canStart {
            Button(String(localized: "Start the Test…", comment: "kind:button · page test")) { model.sheet = .confirm(.start) }
                .primaryButton()
                .accessibilityIdentifier("pageTest.start")
        } else if test.experiment.isSubmittable {
            if test.experiment.state == "REJECTED" { openButton }
            Button(String(localized: "Submit for Review…", comment: "kind:button")) {
                navigator?.openSubmit(.item(ReviewItem.id(.pageTest, test.experiment.id)))
            }
            .primaryButton()
            .accessibilityIdentifier("pageTest.submitForReview")
        } else {
            openButton
        }
    }

    private var openButton: some View {
        Button(String(localized: "Open App Store Connect", comment: "kind:button")) {
            let url = AppStoreConnectWebPage.pageTests(appID: model.app.id)
            if !SampleGuide.stops(url) { openURL(url) }
        }
        .secondaryButton()
        .accessibilityIdentifier("pageTest.openConnect")
    }
}
