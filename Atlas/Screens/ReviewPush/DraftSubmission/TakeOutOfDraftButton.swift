//
//  TakeOutOfDraftButton.swift
//  Atlas
//

import SwiftUI

/// Takes what a group's changes belong to out of its draft submission, then
/// reads the app again, since what can change differs from then on.
struct TakeOutOfDraftButton: View {
    /// What it's about, for VoiceOver.
    let title: String
    let appID: StoreApp.ID
    let items: [DraftSubmissionItem]
    let drafts: DraftSubmissionCenter

    @Environment(WorkspaceNavigator.self) private var navigator

    var body: some View {
        let isWorking = drafts.isTakingOut(items)
        Button {
            Task {
                if await drafts.takeOut(items, appID: appID) { navigator.refreshAfterChange(.version(of: appID)) }
            }
        } label: {
            if isWorking {
                Text("Taking Out…", comment: "kind:button · while something leaves a draft submission")
            } else {
                Text("Take Out of Draft", comment: "kind:button · Review & Push, takes something out of a draft submission so Apple takes changes to it")
            }
        }
        .rowActionButton()
        .fixedSize()
        .disabled(isWorking)
        .accessibilityLabel(Text(String(localized: "Take Out of Draft, \(title)", comment: "kind:accessibility-label · title is the group’s heading")))
        .accessibilityIdentifier("review.draft.takeOut")
    }
}
