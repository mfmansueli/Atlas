//
//  LockedVersionView.swift
//  Atlas
//

import SwiftUI

/// "1.0.5 is Waiting for Review": the next version exists but its texts are
/// locked, so instead of offering a new one the page says why and, while
/// it's with App Review, offers Cancel Submission: once Apple takes it out,
/// the page opens on it, ready to edit. The version shown until then stays
/// one click away, read-only.
struct LockedVersionView: View {
    let viewModel: StorePageViewModel
    let version: StorePageVersion
    /// The version's release, the one the Overview's card follows.
    let release: ReleaseViewModel?

    var body: some View {
        if let release {
            page.modifier(ReleaseConfirmation(viewModel: release))
        } else {
            page
        }
    }

    private var page: some View {
        VStack(spacing: Spacing.small) {
            Image(systemName: "lock")
                .atlasTextStyle(.largeTitle)
                .foregroundStyle(Palette.label3)
                .accessibilityHidden(true)
            Text("\(version.versionString) is \(version.state.title)", comment: "kind:empty-title · Store Page, a version that can’t change now")
                .atlasTextStyle(.title3)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("storePage.locked.title")
            Text(message)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .multilineTextAlignment(.center)
                .frame(maxWidth: Metrics.emptyStateTextWidth)
                .accessibilityIdentifier("storePage.locked.message")
            if let error = release?.actionError {
                InlineMessage.error(error)
                    .atlasTextStyle(.callout)
                    .accessibilityIdentifier("storePage.locked.error")
            }
            buttons
                .padding(.top, Spacing.xxSmall)
        }
        .padding(Spacing.xxLarge)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("storePage.locked")
    }

    private var buttons: some View {
        HStack(spacing: Spacing.small) {
            if release?.busyAction != nil {
                ProgressView()
                    .controlSize(.small)
            }
            if let release, canCancel {
                Button("Cancel Submission") { release.request(.cancelSubmission) }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("storePage.locked.cancel")
            } else {
                Link(destination: NoVersionView.appStoreConnectURL(appID: viewModel.app.id)) {
                    Text("Open App Store Connect")
                }
                .buttonStyle(.bordered)
            }
            Button("View Version \(viewModel.content?.version.versionString ?? "")") {
                viewModel.showsReadOnlyVersion = true
            }
            .accessibilityIdentifier("storePage.viewLiveVersion")
        }
        .disabled(release?.busyAction != nil)
    }

    /// The release follows one version of the app: only when it's this one.
    private var canCancel: Bool {
        release?.canCancelSubmission == true && release?.status?.version.id == version.id
    }

    private var message: String {
        if canCancel {
            return String(
                localized: "Its texts are locked. Cancel the submission to edit them; submitting again starts the review over.",
                comment: "kind:empty-body · Store Page, a version with App Review"
            )
        }
        return version.state.isWithAppReview
            ? String(localized: "Its texts are locked until App Review finishes.", comment: "kind:empty-body · Store Page, a version with App Review")
            : String(
                localized: "Its texts are locked until it’s on the App Store. Create a new version after that.",
                comment: "kind:empty-body · Store Page, an approved version"
            )
    }
}
