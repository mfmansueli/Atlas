//
//  PromotedAppSupportNote.swift
//  Atlas
//

import SwiftUI

/// Whether the app can finish a purchase made on the App Store: the
/// question when nobody knows, and what to do when it can't yet.
struct PromotedAppSupportNote: View {
    let model: PromotedPurchasesModel
    /// Something is promoted: until then there's nothing to finish.
    let hasPurchases: Bool

    var body: some View {
        if hasPurchases {
            switch model.supportState {
            case .supported: EmptyView()
            case .unknown: question
            case .missing: missing
            case .waitingForBuild: waiting
            }
        }
    }

    private var question: some View {
        PromotedNote(
            title: String(localized: "Can \(model.app.name) finish these purchases?", comment: "kind:banner · promoted purchases"),
            text: String(
                localized: "Someone who buys on the App Store has to land in the app. Choose its project and Atlas looks.",
                comment: "kind:why · promoted purchases, whether the app has the code"
            ),
            isWarning: false
        ) {
            Button(String(localized: "Not Yet", comment: "kind:button · the app can't finish these purchases yet")) { model.answer(.notYet) }
                .rowSize()
                .accessibilityIdentifier("pricing.promoted.support.notYet")
            Button(String(localized: "Yes, It Can", comment: "kind:button · the app can finish these purchases")) { model.answer(.canFinish) }
                .rowSize()
                .accessibilityIdentifier("pricing.promoted.support.yes")
            Button(String(localized: "Choose Project Folder…", comment: "kind:button")) { Task { await model.chooseProjectFolder() } }
                .rowActionButton()
                .accessibilityIdentifier("pricing.promoted.support.choose")
        }
        .accessibilityIdentifier("pricing.promoted.support.question")
    }

    private var missing: some View {
        PromotedNote(
            title: String(localized: "\(model.app.name) can’t finish these purchases yet", comment: "kind:banner · promoted purchases"),
            text: missingText,
            isWarning: true
        ) {
            if model.appChange == nil {
                Button(String(localized: "It Already Can", comment: "kind:button · the app can finish these purchases")) { model.answer(.canFinish) }
                    .plainButton()
                    .help(Text("Atlas found no code for it in the project, or you said so.", comment: "kind:tooltip"))
                    .accessibilityIdentifier("pricing.promoted.support.already")
            }
            Button { model.changeTheApp() } label: { AIStartLabel(changeTitle) }
                .rowSize()
                .accessibilityIdentifier("pricing.promoted.support.change")
        }
        .accessibilityIdentifier("pricing.promoted.support.missing")
    }

    private var changeTitle: String {
        switch model.appChange?.phase {
        case .changed, .waitingForBuild, .buildReady: String(localized: "Show Changes…", comment: "kind:button · Change the App…")
        case .running: String(localized: "Show Progress…", comment: "kind:button · Change the App…")
        case .failed, .stopped, nil: String(localized: "Change the App…", comment: "kind:button")
        }
    }

    private var missingText: String {
        model.appChange?.phase == .running
            ? String(localized: "\(model.client()) is changing the app. Then upload a new build.", comment: "kind:why · promoted purchases, Change the App…")
            : String(
                localized: "Someone who buys on the App Store has to land in the app. That needs one change in the code and a new build.",
                comment: "kind:why · promoted purchases, the app has no code for them"
            )
    }

    private var waiting: some View {
        PromotedNote(
            title: String(localized: "The change is in the project", comment: "kind:banner · promoted purchases"),
            text: String(
                localized: "These purchases show up when a build with it is on the App Store.",
                comment: "kind:why · promoted purchases, waiting for a build"
            ),
            isWarning: false
        ) { EmptyView() }
            .accessibilityIdentifier("pricing.promoted.support.waiting")
    }
}

private extension View {
    /// The note's secondary buttons, the size of a row's.
    func rowSize() -> some View {
        buttonStyle(.bordered).controlSize(.regular)
    }
}
