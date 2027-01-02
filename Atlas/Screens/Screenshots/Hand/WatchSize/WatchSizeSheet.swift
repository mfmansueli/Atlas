//
//  WatchSizeSheet.swift
//  Atlas
//

import SwiftUI

/// Apple Watch size (README-DS §33, 560 pt), from Sizes: App Store
/// Connect's six sizes with their watches, and how many screenshots a new one
/// needs. Apple Watch takes one size in every language, so it changes for the
/// whole app: Import Captures… takes them, and nothing changes until then.
struct WatchSizeSheet: View {
    @Bindable var viewModel: ScreenshotsViewModel

    @State private var chosen: PixelSize

    init(viewModel: ScreenshotsViewModel) {
        self.viewModel = viewModel
        _chosen = State(initialValue: viewModel.watchSizeInUse == DeviceSpec.Device.watch.spec.mainSize
            ? viewModel.watchSizes.first { $0 != viewModel.watchSizeInUse } ?? DeviceSpec.Device.watch.spec.mainSize
            : DeviceSpec.Device.watch.spec.mainSize)
    }

    var body: some View {
        let sizes = viewModel.watchSizes
        let inUse = viewModel.watchSizeInUse
        let need = viewModel.watchSizeNeed
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text("Apple Watch size", comment: "kind:sheet-title")
                    .atlasTextStyle(.title2)
                    .accessibilityAddTraits(.isHeader)
                Text("One size for the whole app, the same in every language.", comment: "kind:sheet-body · Apple Watch size")
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding([.horizontal, .top], Spacing.xLarge)
            .padding(.bottom, Spacing.small)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(sizes.enumerated()), id: \.element) { index, size in
                        if index > 0 { Divider() }
                        WatchSizeRow(size: size, isInUse: size == inUse, isSelected: size == chosen, position: (index + 1, of: sizes.count)) {
                            chosen = size
                        }
                    }
                    note(need, inUse: inUse)
                        .padding(.top, Spacing.medium)
                }
                .padding(.horizontal, Spacing.xLarge)
                .padding(.bottom, Spacing.large)
            }
            .scrollBounceBehavior(.basedOnSize)
            Divider()
            HStack(spacing: Spacing.small) {
                Spacer()
                Button("Cancel") { viewModel.handSheet = nil }
                    .secondaryButton()
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("screenshots.watchSize.cancel")
                Button(String(localized: "Import Captures…", comment: "kind:button · Apple Watch size, the new size's screenshots")) {
                    viewModel.importWatchCaptures(at: chosen)
                }
                .primaryButton(isDefault: true)
                .disabled(chosen == inUse)
                .accessibilityIdentifier("screenshots.watchSize.import")
            }
            .buttonBorderShape(.capsule)
            .padding(.horizontal, Spacing.xLarge)
            .padding(.vertical, Spacing.medium)
        }
        .frame(width: Metrics.watchSizeSheetWidth)
        .frame(minHeight: Metrics.watchSizeSheetMinHeight, idealHeight: Metrics.watchSizeSheetHeight, maxHeight: Metrics.watchSizeSheetHeight)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.watchSize")
    }

    private func note(_ need: WatchSizeNeed, inUse: PixelSize?) -> some View {
        chosen == inUse
            ? OrderNote(
                title: String(localized: "The size you have now", comment: "kind:title · Apple Watch size, the one in use chosen"),
                detail: String(localized: "Choose another one to change it in every language.", comment: "kind:note · Apple Watch size, the one in use chosen")
            )
            : OrderNote(title: need.title, detail: need.detail)
    }
}
