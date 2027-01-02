//
//  ScreenshotRestoreSheet.swift
//  Atlas
//

import SwiftUI

/// Restore previous screenshots (README-DS §33, 720 pt): the languages a
/// screenshot push touched and, for the one chosen, what comes back and what
/// comes off. Apple Watch has one size for the app, so there every language
/// goes back together when it changed; elsewhere each goes back on its own.
/// Restoring puts them in Review & Push and never pushes. Changes made by
/// hand and not pushed that it drops are said first.
struct ScreenshotRestoreSheet: View {
    let record: PushRecord
    /// The locale to start on; the first with kept screenshots otherwise.
    var locale: String?
    /// As tall as Review & Push leaves it; the middle scrolls.
    let height: CGFloat
    let onQueued: (ScreenshotRestoredMessage) -> Void
    /// See Them…: the changes a restore drops, on To Push.
    let onSeeChanges: () -> Void

    @Environment(PushController.self) private var push
    @Environment(\.dismiss) private var dismiss
    @State private var draft: ScreenshotRestoreDraft?
    @State private var isLoading = true
    @State private var selected: String?
    @State private var displayType: ScreenshotDisplayType = .iPhone
    @State private var isQueueing = false
    @State private var windowWidth = SheetParentHeightReader.currentWindowWidth()

    private var controller: ScreenshotPushController { push.screenshots }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.medium) {
                    if let draft, let page {
                        content(draft, page: page)
                    } else if isLoading {
                        SkeletonTiles(count: 5)
                            .loadingSkeleton(LoadingCopy.pushScreenshots, identifier: "restore.loading")
                    } else {
                        Text("This Mac doesn’t have these screenshots any more.", comment: "kind:description · Restore previous screenshots")
                            .atlasTextStyle(.callout)
                            .foregroundStyle(Palette.label2)
                            .accessibilityIdentifier("restore.gone")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Spacing.xLarge)
                .padding(.bottom, Spacing.large)
            }
            Divider()
            footer
        }
        .frame(width: Metrics.reviewRestoreSheetWidth, height: height)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("restore.sheet")
        .task { await load() }
    }

    // MARK: - Parts

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text("Restore previous screenshots", comment: "kind:sheet-title")
                .atlasTextStyle(.title2)
                .accessibilityAddTraits(.isHeader)
            Text(ScreenshotRestoreText.subtitle(date: record.date, together: languagesTogether))
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding([.horizontal, .top], Spacing.xLarge)
        .padding(.bottom, Spacing.medium)
    }

    @ViewBuilder
    private func content(_ draft: ScreenshotRestoreDraft, page: ScreenshotRestorePage) -> some View {
        if !lost.isEmpty {
            LostChangesNote(
                title: ScreenshotRestoreText.lostTitle(lost.count),
                detail: ScreenshotRestoreText.lostDetail(lost) { StoreLocaleCatalog.locale(code: $0)?.name ?? $0 },
                onSee: onSeeChanges
            )
        }
        if draft.displays.count > 1 { devicePicker(draft) }
        if isNarrow {
            ScrollView(.horizontal) {
                HStack(spacing: Spacing.small) { languages(draft, page: page) }
            }
            .scrollIndicators(.never)
            .accessibilityIdentifier("restore.locales")
            cards(draft, page: page)
        } else {
            HStack(alignment: .top, spacing: Spacing.large) {
                VStack(alignment: .leading, spacing: 2) { languages(draft, page: page) }
                    .frame(width: Metrics.reviewRestoreLanguagesWidth)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("restore.locales")
                VStack(alignment: .leading, spacing: Spacing.medium) { cards(draft, page: page) }
            }
        }
    }

    private func devicePicker(_ draft: ScreenshotRestoreDraft) -> some View {
        Picker("Display type", selection: $displayType) {
            ForEach(draft.displays) { display in
                Text(display.title).tag(display)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .fixedSize()
        .accessibilityIdentifier("restore.displayType")
    }

    private func languages(_ draft: ScreenshotRestoreDraft, page: ScreenshotRestorePage) -> some View {
        ForEach(draft.pages(on: displayType)) { choice in
            ScreenshotRestoreLanguageRow(
                page: choice, note: ScreenshotRestoreText.note(choice, primaryLocaleName: draft.primaryLocaleName),
                isSelected: choice.id == page.id, fillsWidth: !isNarrow
            ) {
                selected = choice.locale.code
            }
        }
    }

    @ViewBuilder
    private func cards(_ draft: ScreenshotRestoreDraft, page: ScreenshotRestorePage) -> some View {
        ScreenshotRestoreCard(
            title: String(localized: "Comes back", comment: "kind:card-title · Restore previous screenshots"),
            detail: ScreenshotRestoreText.comesBack(page.comesBack),
            empty: page.hasKept
                ? String(localized: "These are on the App Store page already.", comment: "kind:description · Restore previous screenshots")
                : String(
                    localized: "\(page.locale.name) had none of its own then. It shows \(draft.primaryLocaleName)’s again.",
                    comment: "kind:description · Restore previous screenshots"
                ),
            spoken: ScreenshotRestoreText.comesBackSpoken(page.comesBack),
            isLeaving: false,
            shots: page.comesBack.map { image in
                ScreenshotRestoreCard.Shot(
                    id: image.id, image: controller.backupThumbnails[image.id], size: image.pixelSize ?? image.displayType.portraitPixelSize
                )
            }
        )
        ScreenshotRestoreCard(
            title: String(localized: "Comes off", comment: "kind:status · Apple Watch screenshots of the old size"),
            detail: ScreenshotRestoreText.comesOff(page.comesOff),
            empty: draft.liveProblem
                ?? String(localized: "Nothing. What’s on the App Store page stays.", comment: "kind:description · Restore previous screenshots"),
            spoken: ScreenshotRestoreText.comesOffSpoken(page.comesOff),
            isLeaving: true,
            shots: page.comesOff.map { shot in
                ScreenshotRestoreCard.Shot(
                    id: shot.id, image: controller.renderQueue(appID: record.appID, displayType: page.displayType)?.liveImages[shot.id],
                    size: shot.pixelSize ?? page.displayType.portraitPixelSize
                )
            }
        )
        if draft.templateLocales.contains(page.locale.code) {
            Text("Restoring stops re-rendering \(page.locale.name) until you choose Use Template Again, so the next push keeps these.")
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var footer: some View {
        ReviewSheetFooter(sentenceAlignment: .leading) {
            EmptyView()
        } sentence: {
            Text("Goes to Review & Push. Nothing is sent yet.", comment: "kind:footnote · Restore previous screenshots")
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
        } buttons: {
            Button("Cancel") { dismiss() }
                .secondaryButton()
                .keyboardShortcut(.cancelAction)
            Button(ScreenshotRestoreText.button(count: count, losesChanges: !lost.isEmpty)) { queue() }
                .primaryButton(isDefault: true)
                .disabled(requests.isEmpty || isQueueing || !changesSomething)
                .accessibilityIdentifier("restore.queue")
        }
        .padding(.horizontal, Spacing.xLarge)
        .padding(.vertical, Spacing.medium)
    }

    // MARK: - What it restores

    private var page: ScreenshotRestorePage? {
        let pages = draft?.pages(on: displayType) ?? []
        return pages.first { $0.locale.code == selected } ?? pages.first
    }

    private var requests: [ScreenshotRestoreRequest] {
        guard let draft, let page else { return [] }
        return draft.requests(from: page)
    }

    private var count: Int { draft?.count(of: requests) ?? 0 }

    private var lost: [ScreenshotPlanItem] { draft?.lost(to: requests) ?? [] }

    /// Something comes back or comes off: otherwise it's all there already.
    private var changesSomething: Bool {
        guard let draft, let page else { return false }
        let pages = draft.isTogether(on: displayType) ? draft.pages(on: displayType) : draft.pages.filter { $0.locale == page.locale }
        return pages.contains { !$0.comesBack.isEmpty || !$0.comesOff.isEmpty }
    }

    /// How many languages go back at once; nil when each does on its own.
    private var languagesTogether: Int? {
        guard let draft, draft.isTogether(on: displayType) else { return nil }
        return draft.pages(on: displayType).count { !$0.comesBack.isEmpty || !$0.comesOff.isEmpty }
    }

    private var isNarrow: Bool {
        (windowWidth ?? Metrics.minimumWindowWidth) - Metrics.sidebarWidth < Metrics.reviewRestoreStripWidth
    }

    private func load() async {
        let draft = await controller.restoreDraft(for: record)
        self.draft = draft
        isLoading = false
        guard let draft, let first = draft.displays.first else { return }
        displayType = first
        if selected == nil { selected = locale }
    }

    private func queue() {
        guard let draft, let page else { return }
        let (requests, count, dropped) = (requests, count, lost.count)
        isQueueing = true
        Task {
            let queued = await controller.queueRestore(requests, appID: record.appID)
            isQueueing = false
            guard queued else {
                // What went wrong is said over the list on To Push.
                onSeeChanges()
                return
            }
            onQueued(ScreenshotRestoredMessage(
                appID: record.appID, displayType: draft.isTogether(on: displayType) ? .watch : page.displayType,
                toast: ToastMessage(text: ScreenshotRestoreText.queued(count, dropped: dropped))
            ))
        }
    }
}
