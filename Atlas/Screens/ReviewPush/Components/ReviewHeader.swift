//
//  ReviewHeader.swift
//  Atlas
//

import SwiftUI

/// "Review changes", the count, the This app | All apps switch (with the
/// page Push and Submit… opened it on, first), the source
/// filter and "Reject All from Claude Code". The switch and the filter only
/// show when there's a choice to make, and turn into menus when their words
/// don't fit: the title is never cut, and the sheet never gets wider.
struct ReviewHeader: View {
    @Bindable var viewModel: ReviewPushViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Review changes")
                        .font(.title2.weight(.semibold))
                    Text(viewModel.subtitle)
                        .font(.callout)
                        .foregroundStyle(Palette.label2)
                }
                .frame(minWidth: Metrics.reviewSheetTextMinWidth, alignment: .leading)
                Spacer()
                if let appName = viewModel.selectedAppName, viewModel.showsScopeSwitch {
                    ViewThatFits(in: .horizontal) {
                        scopePicker(appName).pickerStyle(.segmented)
                        scopePicker(appName).pickerStyle(.menu)
                    }
                    .layoutPriority(1)
                }
            }
            if viewModel.showsSourceFilter || !viewModel.assistantsInScope.isEmpty {
                sourceRow
            }
        }
        .padding(.horizontal, Spacing.xLarge)
        .padding(.top, Spacing.xLarge)
        .padding(.bottom, Spacing.medium)
    }

    private func scopePicker(_ appName: String) -> some View {
        Picker("Scope", selection: $viewModel.scope) {
            if let page = viewModel.pageFocus {
                Text("\(page.name) · \(viewModel.pageCount)").tag(ReviewScope.productPage(page.pageID))
            }
            if let section = viewModel.sectionFocus {
                Text("\(section.fullTitle) · \(viewModel.sectionCount)").tag(ReviewScope.section(section))
            }
            Text("\(appName) · \(viewModel.thisAppCount)").tag(ReviewScope.thisApp)
            if viewModel.thisAppCount != viewModel.allAppsCount {
                Text("All apps · \(viewModel.allAppsCount)").tag(ReviewScope.allApps)
            }
        }
        .labelsHidden()
        .fixedSize()
        .accessibilityIdentifier("review.scope")
    }

    private var sourceRow: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Spacing.small) {
                if viewModel.showsSourceFilter {
                    sourceFilter.pickerStyle(.segmented)
                }
                Spacer()
                rejectButtons
            }
            WrappingRow {
                if viewModel.showsSourceFilter {
                    sourceFilter.pickerStyle(.menu)
                }
                WrappingRow { rejectButtons }
                    .growsInRow(alignment: .trailing)
            }
        }
    }

    private var sourceFilter: some View {
        HStack(spacing: Spacing.small) {
            Text("Source")
                .font(.callout)
                .foregroundStyle(Palette.label2)
            Picker("Source", selection: $viewModel.sourceFilter) {
                ForEach(viewModel.sourceOptions) { option in
                    Text("\(option.title) \(option.count)").tag(option.filter)
                }
            }
            .labelsHidden()
            .fixedSize()
            .accessibilityIdentifier("review.sourceFilter")
        }
    }

    private var rejectButtons: some View {
        ForEach(viewModel.assistantsInScope, id: \.self) { client in
            Button("Reject All from \(client.inSentence)", role: .destructive) {
                viewModel.rejectAll(fromAssistant: client)
            }
            .buttonBorderShape(.capsule)
            .controlSize(.regular)
            .accessibilityIdentifier("review.rejectAll")
        }
    }
}
