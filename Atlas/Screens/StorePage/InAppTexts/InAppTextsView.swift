//
//  InAppTextsView.swift
//  Atlas
//

import SwiftUI

/// In-App Texts: the subscription group name, each subscription's display
/// name (30) and description (55), and in-app purchase names, per locale.
/// A cell opens a popover to edit it; edits are queued like the listing's.
struct InAppTextsView: View {
    let viewModel: StorePageViewModel

    private static let localeWidth: CGFloat = 180
    private static let minimumColumnWidth: CGFloat = 138
    private static let gap = Spacing.small
    private static let inset = Spacing.medium

    private var model: InAppTextsViewModel { viewModel.inAppTexts }

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            content
            Divider()
            Text("""
            On the purchase sheet and in Settings → Subscriptions. Character limits: display name 30, description 55 (45 \
            for an in-app purchase). Click a cell to edit.
            """)
            .font(.subheadline)
            .foregroundStyle(Palette.label2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.large)
            .padding(.vertical, Spacing.small)
        }
        .task { await model.load(listing: viewModel.nextListing) }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("storePage.inAppTexts")
    }

    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .idle, .loading:
            StorePageTableSkeleton()
                .loadingSkeleton(LoadingCopy.inAppTexts, identifier: "storePage.inAppTexts.loading")
        case let .failed(message):
            StorePageErrorView(message: message) {
                Task { await model.load(listing: viewModel.nextListing, force: true) }
            }
        case let .loaded(loaded):
            if loaded.isEmpty {
                ContentUnavailableView(
                    "No subscriptions or In-App Purchases",
                    systemImage: "cart",
                    description: Text("Names and descriptions show here once the app sells something in App Store Connect.")
                )
            } else if let matrix = model.matrix {
                grid(matrix)
            }
        }
    }

    private func grid(_ matrix: InAppTextMatrix) -> some View {
        GeometryReader { proxy in
            let columns = matrix.columns
            let minimum = Self.localeWidth + CGFloat(columns.count) * (Self.minimumColumnWidth + Self.gap) + Self.inset * 2
            let width = max(proxy.size.width, minimum)
            let columnWidth = (width - Self.inset * 2 - Self.localeWidth - CGFloat(columns.count) * Self.gap) / CGFloat(max(columns.count, 1))
            ScrollView([.vertical, .horizontal]) {
                LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
                    Section {
                        ForEach(matrix.displayLocales) { locale in
                            row(locale, columns: columns, columnWidth: columnWidth)
                            Divider()
                        }
                    } header: {
                        header(columns, columnWidth: columnWidth)
                    }
                }
                .frame(width: width)
            }
            .leavesChatRoom()
        }
    }

    private func header(_ columns: [InAppTextColumn], columnWidth: CGFloat) -> some View {
        HStack(spacing: Self.gap) {
            Text("Locale")
                .frame(width: Self.localeWidth, alignment: .leading)
            ForEach(columns) { column in
                Text("\(column.title) \(Text("· \(column.field.limit.maximum)").foregroundStyle(Palette.label2))")
                    // "Lumen Plus · Monthly · description" with several groups.
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .help(column.title)
                    .frame(width: columnWidth, alignment: .leading)
            }
        }
        .font(.callout.weight(.medium))
        .foregroundStyle(Palette.label2)
        .padding(.horizontal, Self.inset)
        .padding(.vertical, Spacing.xSmall)
        .frame(minHeight: 28)
        .background(Palette.content)
        .overlay(alignment: .bottom) { Divider() }
        .accessibilityHidden(true)
    }

    private func row(_ locale: StoreLocale, columns: [InAppTextColumn], columnWidth: CGFloat) -> some View {
        HStack(spacing: Self.gap) {
            LocaleLabel(locale: locale, showsTags: false)
                .frame(width: Self.localeWidth, alignment: .leading)
            ForEach(columns) { column in
                InAppTextCell(model: model, column: column, locale: locale)
                    .frame(width: columnWidth)
            }
        }
        .padding(.horizontal, Self.inset)
        .frame(minHeight: 34)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("storePage.inAppRow.\(locale.code)")
    }
}
