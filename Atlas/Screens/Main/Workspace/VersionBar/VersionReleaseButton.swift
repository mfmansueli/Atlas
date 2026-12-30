//
//  VersionReleaseButton.swift
//  Atlas
//

import SwiftUI

/// Cancel Submission… or Release 1.4 Now, whichever the version takes, in a
/// page's version bar. Both ask first with the Overview's own question
/// (`ReleaseConfirmation`), and show that they're working until App Store
/// Connect answers. Nothing while neither applies.
struct VersionReleaseButton: View {
    let context: StoreVersionContext
    /// The version's release (`WorkspaceSectionModels.release(of:)`).
    let release: ReleaseViewModel
    /// The button's identifier is this and its name.
    var identifier = "versionBar"

    var body: some View {
        if context.canCancelSubmission, release.canCancelSubmission || release.busyAction == .cancelSubmission {
            button(.cancelSubmission, id: "cancelSubmission") {
                Text("Cancel Submission…", comment: "kind:button · version card")
            }
            .secondaryButton()
            .modifier(ReleaseConfirmation(viewModel: release))
        } else if context.canRelease {
            button(.releaseNow, id: "releaseNow") {
                Text("Release \(context.nextNumber) Now", comment: "kind:button · an approved version")
            }
            .primaryButton()
            .modifier(ReleaseConfirmation(viewModel: release))
        }
    }

    private func button(_ action: ReleaseAction, id: String, title: () -> Text) -> some View {
        Button {
            release.request(action)
        } label: {
            HStack(spacing: Spacing.xSmall) {
                if release.busyAction == action {
                    ProgressView()
                        .controlSize(.small)
                }
                title()
            }
        }
        .disabled(release.busyAction != nil)
        .accessibilityIdentifier("\(identifier).\(id)")
    }
}
