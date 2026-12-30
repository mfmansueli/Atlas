//
//  ReviewPushViewModel.swift
//  Atlas
//

import Foundation
import Observation

/// The review sheet's state: which changes show (scope and source), which
/// are checked, and the actions on them. Pushing hands the changes to the
/// shared `PushController`, so the sheet can close while it runs.
@MainActor
@Observable
final class ReviewPushViewModel {
    var scope: ReviewScope
    /// The custom product page Push and Submit… opened the sheet on; it
    /// adds that page to the scope switch (board 54).
    var pageFocus: ReviewPageFocus?
    /// The section the toolbar's “N not pushed” opened it on.
    private(set) var sectionFocus: AppWorkspaceSection?
    /// nil shows every source.
    var sourceFilter: ChangeSourceFilter?
    var selection: Set<PendingChange.ID> = []
    /// Screenshot images left out of Push Selected; every image starts
    /// checked (`ReviewPushViewModel+Screenshots`).
    var uncheckedImages: Set<ScreenshotPlanItem.ID> = []
    /// A screenshot, header, search image or App Preview clicked, shown
    /// large over the sheet (`ReviewPushViewModel+Viewer`).
    var viewer: ReviewViewer?

    let queue: ChangeQueue
    let push: PushController
    /// What Apple says the waiting prices do to the people subscribed now.
    let pricePreviews = PriceChangePreviewStore()
    /// Which changes belong to something in a draft submission
    /// (`ReviewPushViewModel+DraftSubmission`).
    let drafts: DraftSubmissionCenter
    let selectedAppID: StoreApp.ID?
    /// The selected app's version that can still change, as its release
    /// model read it (`ReviewPushViewModel+Version`).
    @ObservationIgnored var editableVersion: @MainActor () -> ReviewPushVersion? = { nil }
    /// The selected app's suggestions per section, for "Nothing to push".
    @ObservationIgnored var suggestionCounts: @MainActor () -> SectionBadgeCounts? = { nil }
    private let appName: (StoreApp.ID) -> String
    private let pushConfirmation: PushConfirmation
    private let confirmsPriceIncreases: Bool

    init(
        queue: ChangeQueue,
        push: PushController,
        selectedAppID: StoreApp.ID?,
        appName: @escaping (StoreApp.ID) -> String,
        pushConfirmation: PushConfirmation = .overFifty,
        confirmsPriceIncreases: Bool = true
    ) {
        self.queue = queue
        self.push = push
        drafts = DraftSubmissionCenter(queue: queue) { [weak push] in push?.transport }
        self.selectedAppID = selectedAppID
        self.appName = appName
        self.pushConfirmation = pushConfirmation
        self.confirmsPriceIncreases = confirmsPriceIncreases
        let hasAppChanges = selectedAppID.map { queue.hasChanges(for: $0) } ?? false
        scope = hasAppChanges || queue.changes.isEmpty ? .thisApp : .allApps
    }

    // MARK: - What shows

    var selectedAppName: String? { selectedAppID.map(appName) }
    var thisAppCount: Int { (selectedAppID.map { queue.count(for: $0) } ?? 0) + imageCount(thisAppOnly: true) }
    var allAppsCount: Int { queue.totalCount + imageCount(thisAppOnly: false) }

    /// The page's own changes, for its segment.
    var pageCount: Int {
        guard let pageFocus else { return 0 }
        return queue.changes(for: pageFocus.appID).count(where: pageFocus.owns)
    }

    /// The focused section's changes, with Screenshots' images.
    var sectionCount: Int {
        guard let sectionFocus, let selectedAppID else { return 0 }
        let images = sectionFocus == .screenshots ? imageCount(thisAppOnly: true) : 0
        return queue.count(for: selectedAppID, section: sectionFocus) + images
    }

    /// This app | All apps, only when other apps have changes too; with a
    /// page or a section in focus, whenever the app has more than its
    /// changes.
    var showsScopeSwitch: Bool {
        guard selectedAppName != nil else { return false }
        if pageFocus != nil { return thisAppCount != pageCount || thisAppCount != allAppsCount }
        if sectionFocus != nil { return thisAppCount != sectionCount || thisAppCount != allAppsCount }
        return thisAppCount != allAppsCount
    }

    /// Opens on one page's changes, when it has any.
    func focus(on page: ReviewPageFocus) {
        guard page.appID == selectedAppID else { return }
        pageFocus = page
        if pageCount > 0 { scope = .productPage(page.pageID) }
    }

    /// “Push 3 from Store Page…”: under a section's scope, the push takes
    /// only what's shown.
    static func pushTitle(_ count: Int, from section: AppWorkspaceSection) -> String {
        String(localized: "Push \(count) from \(section.fullTitle)…")
    }

    /// Opens on one section's changes, when it has any.
    func focus(on section: AppWorkspaceSection) {
        guard selectedAppID != nil else { return }
        sectionFocus = section
        if sectionCount > 0 { scope = .section(section) }
    }

    /// The source filter, only when text changes come from more than one
    /// source, or one is picked. Images alone need none, as the design
    /// draws them.
    var showsSourceFilter: Bool {
        (!scopedChanges.isEmpty && sourceOptions.count > 2) || sourceFilter != nil
    }

    /// Changes in the current scope, before the source filter.
    var scopedChanges: [PendingChange] {
        switch scope {
        case .thisApp: return selectedAppID.map { queue.changes(for: $0) } ?? []
        case .allApps: return queue.changes
        case let .productPage(pageID):
            guard let pageFocus, pageFocus.pageID == pageID else { return [] }
            return queue.changes(for: pageFocus.appID).filter(pageFocus.owns)
        case let .section(section):
            return selectedAppID.map { queue.changes(for: $0, section: section) } ?? []
        }
    }

    var visibleChanges: [PendingChange] {
        guard let sourceFilter else { return scopedChanges }
        return scopedChanges.filter { $0.source.filter == sourceFilter }
    }

    /// All, then You, Machine translation and each assistant that has
    /// changes in scope.
    var sourceOptions: [ReviewSourceOption] {
        let scoped = queue.counted(scopedChanges).map(\.source.filter) + scopedImages.map(\.source.filter)
        var options = [ReviewSourceOption(filter: nil, count: scoped.count)]
        var order: [ChangeSourceFilter] = [.you, .machineTranslation]
        for filter in scoped where !order.contains(filter) {
            order.append(filter)
        }
        for filter in order {
            let count = scoped.count { $0 == filter }
            if count > 0 { options.append(ReviewSourceOption(filter: filter, count: count)) }
        }
        return options
    }

    /// Assistants with proposals in scope, for "Reject All from …": all of
    /// them under All, the one picked under its own filter, none otherwise.
    var assistantsInScope: [String] {
        if let sourceFilter, !sourceFilter.isAssistant { return [] }
        var clients: [String] = []
        for change in scopedChanges {
            for source in [change.source, change.alternative?.source].compactMap(\.self) {
                if case let .assistant(client) = source, !clients.contains(client) { clients.append(client) }
            }
        }
        if case let .assistant(client) = sourceFilter { return clients.filter { $0 == client } }
        return clients
    }

    /// Visible changes grouped by app, then by heading, in the order made.
    var appGroups: [ReviewAppGroup] {
        var apps: [ReviewAppGroup] = []
        let steps = queue.versionSteps
        for change in visibleChanges {
            let appIndex = apps.firstIndex { $0.id == change.appID } ?? {
                apps.append(ReviewAppGroup(id: change.appID, appName: appName(change.appID), groups: []))
                return apps.count - 1
            }()
            let groupID = "\(change.appID)|\(change.section.rawValue)|\(change.group)"
            if let groupIndex = apps[appIndex].groups.firstIndex(where: { $0.id == groupID }) {
                apps[appIndex].groups[groupIndex].changes.append(change)
            } else {
                apps[appIndex].groups.append(ReviewChangeGroup(
                    id: groupID,
                    title: change.group,
                    section: change.section,
                    groupID: change.groupID,
                    note: change.groupNote,
                    changes: [change],
                    versionSteps: steps
                ))
            }
        }
        for appIndex in apps.indices {
            for index in apps[appIndex].groups.indices {
                guard let note = AppTagReviewNote.text(for: apps[appIndex].groups[index].changes, pushing: visibleChanges) else { continue }
                apps[appIndex].groups[index].note = note
            }
        }
        return apps
    }

    var attentionCount: Int { visibleChanges.count(where: \.isBlocked) }

    var subtitle: String {
        let count = queue.count(of: visibleChanges)
        if SampleStage.isOpen, count == 0, imagesSubtitle == nil { return SampleText.emptyReview }
        if count == 0, let images = imagesSubtitle { return images }
        var changes = count == 1 ? String(localized: "1 change") : String(localized: "\(count) changes")
        if let images = imagesCountTitle { changes += " · " + images }
        guard attentionCount > 0 else { return changes }
        return changes + " · " + (attentionCount == 1 ? String(localized: "1 needs attention") : String(localized: "\(attentionCount) need attention"))
    }

    var pushableChanges: [PendingChange] { visibleChanges.filter { !$0.isBlocked } }
    var selectedPushableChanges: [PendingChange] { pushableChanges.filter { selection.contains($0.id) } }

    /// How many changes a push of `changes` sends, with `images`: a
    /// version counts when nothing for it goes along (`ChangeCount`).
    func pushCount(of changes: [PendingChange], with images: [ScreenshotPlanItem] = []) -> Int {
        let creations = creations(for: screenshotPlans, sending: Set(images.map(\.id)))
        return ChangeCount.counted(changes, imagesWaitFor: Set(creations.map(\.id))).count
    }

    var estimate: PushEstimate { PushEstimate(changes: selection.isEmpty ? pushableChanges : selectedPushableChanges) }

    /// What the footer says about options that are on, e.g. "2 declarations
    /// publish immediately when pushed": one line per kind of option, for
    /// the changes a push would send.
    var optionFootnotes: [String] {
        let changes = selection.isEmpty ? pushableChanges : selectedPushableChanges
        var counts: [(footnote: ChangeOptionFootnote, count: Int)] = []
        for change in changes {
            guard let option = change.option, option.isEffective, let footnote = option.footnote else { continue }
            if let index = counts.firstIndex(where: { $0.footnote == footnote }) {
                counts[index].count += 1
            } else {
                counts.append((footnote, 1))
            }
        }
        return counts.map { $0.footnote.text(count: $0.count) }
    }

    // MARK: - Selection

    func isSelected(_ id: PendingChange.ID) -> Bool { selection.contains(id) }

    func toggle(_ id: PendingChange.ID) {
        if selection.contains(id) { selection.remove(id) } else { selection.insert(id) }
    }

    /// "Create the Polish page" is checked when all its writes are.
    func isSelected(_ creation: ReviewCreation) -> Bool {
        !creation.isBlocked && creation.changeIDs.allSatisfy(selection.contains)
    }

    /// Checks or unchecks what's created and every field it comes with.
    func toggle(_ creation: ReviewCreation) {
        if isSelected(creation) {
            selection.subtract(creation.changeIDs)
        } else if !creation.isBlocked {
            selection.formUnion(creation.changeIDs)
        }
    }

    // MARK: - Actions

    func discard(_ id: PendingChange.ID) {
        selection.remove(id)
        queue.discard(id: id)
    }

    /// Discards what would be created, with its fields.
    func discard(_ creation: ReviewCreation) {
        selection.subtract(creation.changeIDs)
        // The screenshots that go in a new version go with it.
        screenshots.discardImages(waitingFor: Set(creation.changeIDs))
        queue.discard(ids: creation.changeIDs)
    }

    /// "Discard All": every change the sheet shows.
    func discardVisible() {
        let ids = visibleChanges.map(\.id)
        selection.subtract(ids)
        screenshots.discardImages(waitingFor: Set(ids))
        queue.discard(ids: ids)
    }

    func rejectAll(fromAssistant client: String) {
        queue.rejectAll(fromAssistant: client)
        if sourceFilter == .assistant(client) { sourceFilter = nil }
        selection.formIntersection(queue.changes.map(\.id))
    }

    func keepMine(_ id: PendingChange.ID) { queue.keepMine(id: id) }
    func useRemote(_ id: PendingChange.ID) { discard(id) }

    func resolveAlternative(_ id: PendingChange.ID, keepAlternative: Bool) {
        queue.resolveAlternative(id: id, keepAlternative: keepAlternative)
    }

    /// Flips a change's option, e.g. "Publish to the App Store".
    func setOption(_ id: PendingChange.ID, isOn: Bool) {
        queue.setOption(id: id, isOn: isOn)
    }

    /// Keeps an assistant's proposal that waited for the person (an
    /// event's art), and selects it for the push.
    func accept(_ id: PendingChange.ID) {
        queue.accept(id: id)
        selection.insert(id)
    }

    /// What a push of `changes` should confirm first, if anything: a large
    /// push, price increases existing subscribers may have to agree to, or
    /// price cuts of 30% or more (`PendingChange.isLargePriceCut`), which
    /// lower what everyone pays. Both price lines follow Settings' "Ask
    /// before pushing price changes".
    func confirmationMessage(for changes: [PendingChange]) -> String? {
        var lines: [String] = []
        let count = pushCount(of: changes)
        if pushConfirmation.requiresConfirmation(changeCount: count) {
            lines.append(String(localized: "\(count) changes go to App Store Connect, up to \(PushSchedule.concurrentChanges) at once."))
        }
        let increases = changes.count { $0.section == .subscriptionPricing && ($0.deltaPercent ?? 0) > 0 }
        if confirmsPriceIncreases, increases > 0 {
            lines.append(String(localized: "\(increases) prices go up. Apple may ask existing subscribers to agree before they renew."))
        }
        let cuts = changes.count(where: \.isLargePriceCut)
        if confirmsPriceIncreases, cuts > 0 {
            lines.append(Self.cutLine(cuts))
        }
        return lines.isEmpty ? nil : lines.joined(separator: "\n\n")
    }

    /// Risk level 3: what goes, who it reaches, when, and how to undo it.
    static func cutLine(_ count: Int) -> String {
        count == 1
            ? String(localized: """
            1 price drops by \(PendingChange.largeCut)% or more. Buyers pay less once Apple processes it; Activity’s Restore Previous \
            Values puts it back.
            """, comment: "kind:confirmation · Review & Push, before a push with a large price cut")
            : String(localized: """
            \(count) prices drop by \(PendingChange.largeCut)% or more. Buyers pay less once Apple processes them; Activity’s Restore \
            Previous Values puts them back.
            """, comment: "kind:confirmation · Review & Push, before a push with large price cuts")
    }

    /// Starts pushing; the sheet switches to the progress list.
    func startPush(_ changes: [PendingChange]) {
        selection.subtract(changes.map(\.id))
        push.push(changes)
    }
}
