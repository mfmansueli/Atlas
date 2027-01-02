//
//  ScreenshotSizeSwapView.swift
//  Atlas
//

import SwiftUI

/// SetSwap (README-DS §33): Apple Watch screenshots changing size, in every
/// language, as one group: what goes up, what comes off, and that nothing
/// comes off before the new ones are there. It goes or stays as a whole,
/// because the size is one for the app.
struct ScreenshotSizeSwapView: View {
    let swap: ScreenshotSizeSwap
    let viewModel: ReviewPushViewModel
    let primaryLocaleName: String

    private var text: ScreenshotSizeSwapText { ScreenshotSizeSwapText(swap: swap) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            if let adding = swap.adding {
                row(adding, title: text.adds(adding), detail: WatchSizeText.shares(adding.shares), isLeaving: false)
            }
            ForEach(swap.leaving, id: \.size) { side in
                if swap.adding != nil || side != swap.leaving.first { Divider().padding(.leading, Spacing.medium) }
                row(side, title: text.takesOff(side), detail: text.takesOffDetail(side), isLeaving: true)
            }
            if swap.addsFirst {
                OrderNote(title: text.orderTitle, detail: text.orderDetail)
                    .padding(.horizontal, Spacing.medium)
                    .padding(.top, Spacing.xxSmall)
                    .padding(.bottom, Spacing.medium)
            }
        }
        .background(Palette.raised)
        .clipShape(RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.banner, style: .continuous)
                .strokeBorder(Palette.separator, lineWidth: 0.5)
        }
        .opacity(isIncluded ? 1 : 0.55)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("review.shots.swap")
    }

    private var isIncluded: Bool { swap.items.allSatisfy(viewModel.isChecked) }

    private var header: some View {
        HStack(spacing: Spacing.small) {
            Toggle(isOn: Binding(get: { isIncluded }, set: { viewModel.include(swap.items, $0) })) {
                Text(text.heading)
                    .atlasTextStyle(.headline)
            }
            .toggleStyle(.checkbox)
            .accessibilityLabel(Text("Include \(text.heading)"))
            .accessibilityIdentifier("review.shots.swap.check")
            Spacer(minLength: Spacing.small)
            Button {
                viewModel.discardImages(swap.items)
            } label: {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.bold))
                    .frame(width: 16, height: 16)
                    .contentShape(Circle())
            }
            .buttonStyle(.borderless)
            .foregroundStyle(Palette.label2)
            .background(Palette.fill1, in: Circle())
            .help(String(localized: "Keep the current set", comment: "kind:tooltip · Review & Push, leaves an Apple Watch size change out"))
            .accessibilityLabel(Text("Discard \(text.heading)"))
            .accessibilityIdentifier("review.shots.swap.discard")
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.small)
        .background(Palette.fill1)
    }

    private func row(_ side: ScreenshotSizeSwap.Side, title: String, detail: String, isLeaving: Bool) -> some View {
        let item = side.sample
        return ScreenshotSizeSwapRow(
            title: title,
            detail: detail,
            pill: isLeaving ? String(localized: "Comes off", comment: "kind:status · Apple Watch screenshots of the old size") : text.addsPill(),
            isLeaving: isLeaving,
            spoken: isLeaving ? ScreenshotSizeSwapText.comesOffSpoken(side.count, at: side.size) : text.addsSpoken(side),
            image: item.flatMap { isLeaving ? viewModel.screenshots.oldImage(for: $0) : viewModel.screenshots.newImage(for: $0) },
            aspect: CGFloat(side.size.height) / CGFloat(max(1, side.size.width)),
            isLoading: item != nil
        ) {
            guard let item, let group = swap.groups.first(where: { $0.items.contains { $0.id == item.id } }) else { return }
            viewModel.openScreenshot(item, in: group, side: isLeaving ? .live : .new, primaryLocaleName: primaryLocaleName)
        }
    }
}
