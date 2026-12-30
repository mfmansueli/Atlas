//
//  ReviewerFilesSection.swift
//  Atlas
//

import SwiftUI

/// App Review's files for the reviewer: a demo video, a license. What App
/// Store Connect has with the version, what waits in Review & Push, and
/// Add Files…. Assistants neither see nor add them.
struct ReviewerFilesSection: View {
    @Bindable var viewModel: AppInformationViewModel

    static let identifier = "appInformation.review.files"

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            AppInformationFormSection(title: String(localized: "Files for the reviewer", comment: "kind:section-title · App Review")) {
                files
                AppInformationFormRow(
                    label: String(localized: "Add a file", comment: "kind:label · App Review, files for the reviewer"),
                    detail: hint, whereShown: AppInformationFieldPlacement.onlyApple
                ) {
                    Button(String(localized: "Add Files…", comment: "kind:button · App Review, files for the reviewer"), action: choose)
                        .disabled(!viewModel.canAddReviewerFiles || viewModel.isAddingReviewerFiles)
                        .accessibilityIdentifier("\(Self.identifier).add")
                }
            }
            if let problem = viewModel.reviewerFileProblem {
                Text(problem)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.err)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("\(Self.identifier).problem")
            }
        }
        .task(id: viewModel.reviewerFilesDetailID) { await viewModel.loadReviewerFiles() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Self.identifier)
    }

    @ViewBuilder
    private var files: some View {
        switch viewModel.reviewerFiles {
        case .idle, .loading:
            SkeletonTableRows(count: 1, cells: 1, cellWidth: Metrics.skeletonURLCellWidth, showsDividers: false)
                .padding(Spacing.medium)
                .loadingSkeleton(LoadingCopy.reviewerFiles, identifier: "\(Self.identifier).loading")
            Divider()
        case let .failed(message):
            AccessibilityLoadErrorView(message: message, requestLine: nil, identifier: Self.identifier) {
                Task { await viewModel.loadReviewerFiles() }
            }
            .padding(Spacing.small)
            Divider()
        case .loaded:
            EmptyView()
        }
        ForEach(viewModel.reviewerFileItems) { item in
            ReviewerFileRow(item: item, onRemove: { viewModel.removeReviewerFile(item) }, onKeep: { viewModel.keepReviewerFile(item) })
            Divider()
        }
    }

    private var hint: String {
        viewModel.canAddReviewerFiles || !viewModel.isReviewEditable
            ? String(
                localized: "A demo video or a license, for example: a PDF, an image, an MP4 or a ZIP.",
                comment: "kind:hint · App Review, files for the reviewer"
            )
            : String(localized: "Add the contact first. Apple keeps the files with it.", comment: "kind:hint · App Review, files for the reviewer")
    }

    private func choose() {
        guard let urls = ReviewerFilePanel.choose() else { return }
        Task { await viewModel.addReviewerFiles(urls) }
    }
}
