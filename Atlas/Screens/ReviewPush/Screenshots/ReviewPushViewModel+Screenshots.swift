//
//  ReviewPushViewModel+Screenshots.swift
//  Atlas
//

import Foundation

/// Screenshots in Review & Push: the images each app's plan would send,
/// filtered by the same scope and source as the text changes, with their
/// checkboxes, discards and the push.
extension ReviewPushViewModel {
    var screenshots: ScreenshotPushController { push.screenshots }

    /// The plans in scope, before the source filter.
    var scopedScreenshotPlans: [ScreenshotPushPlan] {
        switch scope {
        case .thisApp: screenshots.plans(for: selectedAppID.map { [$0] } ?? [])
        case .allApps: screenshots.orderedPlans
        // The default page's screenshots aren't the page's: they're left
        // for This app.
        case .productPage: []
        // Planned images are Screenshots' changes.
        case let .section(section):
            section == .screenshots ? screenshots.plans(for: selectedAppID.map { [$0] } ?? []) : []
        }
    }

    var scopedImages: [ScreenshotPlanItem] { scopedScreenshotPlans.flatMap(\.items) }

    /// The plans in scope with only the images the source filter shows.
    var screenshotPlans: [ScreenshotPushPlan] {
        guard let sourceFilter else { return scopedScreenshotPlans }
        return scopedScreenshotPlans.map { plan in
            var plan = plan
            plan.groups = plan.groups.compactMap { group in
                var group = group
                group.items = group.items.filter { $0.source.filter == sourceFilter }
                return group.items.isEmpty ? nil : group
            }
            plan.kept = plan.kept.filter { $0.source.filter == sourceFilter }
            return plan
        }
    }

    var visibleImages: [ScreenshotPlanItem] { screenshotPlans.flatMap(\.items) }

    /// Whether the screenshot section shows: images, renders left out, or
    /// discards to undo.
    var showsScreenshots: Bool { screenshotPlans.contains { !$0.isEmpty } }

    /// Images a push can send: not while Apple has their version.
    var pushableImages: [ScreenshotPlanItem] { screenshotPlans.filter(\.canPush).flatMap(\.items) }

    var checkedImages: [ScreenshotPlanItem] { pushableImages.filter { !uncheckedImages.contains($0.id) } }

    /// Some images are unchecked but not all: Push Selected sends the rest.
    var hasPartialImageSelection: Bool {
        let checked = checkedImages.count
        return checked > 0 && checked < pushableImages.count
    }

    var keptImages: [ScreenshotPlanItem] { screenshotPlans.flatMap(\.kept) }

    /// Renders failing a check, in scope.
    var failedRenders: [ScreenshotPlanExclusion] { screenshotPlans.flatMap(\.failedChecks) }

    /// Renders waiting for a localization, in scope.
    var unlocalizedRenders: [ScreenshotPlanExclusion] { screenshotPlans.flatMap(\.missingLocalizations) }

    /// Those renders go in a version the push creates: writing their
    /// language's page is enough.
    var unlocalizedGoWithPage: Bool { unlocalizedRenders.allSatisfy(\.goesWithPage) }

    /// The new languages' pages that images can go with: another set of
    /// them plans the images again.
    var pagesForImages: Set<PendingChange.ID> {
        Set(queue.drafts.flatMap { queue.newPages(for: $0.queuedVersion).values })
    }

    /// Images, and Autopilot's extras, waiting to go.
    func imageCount(thisAppOnly: Bool) -> Int {
        guard thisAppOnly else { return screenshots.imageCount + extras.itemCount }
        let extrasCount = selectedAppID.flatMap { extras.plans[$0] }?.items.count ?? 0
        return (selectedAppID.flatMap { screenshots.plans[$0] }?.countedItems.count ?? 0) + extrasCount
    }

    /// "40 images in 8 sets", or nil without images.
    var imagesCountTitle: String? {
        let images = screenshotPlans.reduce(0) { $0 + $1.countedItems.count }
        guard images > 0 else { return nil }
        let sets = screenshotPlans.reduce(0) { total, plan in
            total + plan.groups.count - (plan.sizeSwap?.adding == nil ? 0 : plan.groups.count { $0.replacement != nil })
        }
        let imageText = images == 1 ? String(localized: "1 image") : String(localized: "\(images) images")
        let setText = sets == 1 ? String(localized: "1 set") : String(localized: "\(sets) sets")
        return String(localized: "\(imageText) in \(setText)")
    }

    /// The header's line when only images wait.
    var imagesSubtitle: String? {
        guard let count = imagesCountTitle else { return nil }
        let explanation = String(
            localized: "old → new for each slot. Uncheck an image to leave it out of this push; discard it to keep the current one.",
            comment: "kind:description · Review & Push, screenshots"
        )
        return "\(count) · \(explanation)"
    }

    // MARK: - Checkboxes

    func isChecked(_ item: ScreenshotPlanItem) -> Bool { !uncheckedImages.contains(item.id) }

    func toggle(_ item: ScreenshotPlanItem) {
        if uncheckedImages.contains(item.id) { uncheckedImages.remove(item.id) } else { uncheckedImages.insert(item.id) }
    }

    /// A group's checkbox: on when every image is, off when none is,
    /// mixed otherwise (nil).
    func checkState(of group: ScreenshotPlanGroup) -> Bool? {
        let checked = group.items.count(where: isChecked)
        if checked == group.items.count { return true }
        return checked == 0 ? false : nil
    }

    func toggle(_ group: ScreenshotPlanGroup) {
        let ids = group.items.map(\.id)
        if checkState(of: group) == true { uncheckedImages.formUnion(ids) } else { uncheckedImages.subtract(ids) }
    }

    /// Checks or unchecks `items` together: an Apple Watch size change goes
    /// as a whole.
    func include(_ items: [ScreenshotPlanItem], _ isIncluded: Bool) {
        let ids = items.map(\.id)
        if isIncluded { uncheckedImages.subtract(ids) } else { uncheckedImages.formUnion(ids) }
    }

    // MARK: - Discards

    /// Keeps what's live for `item`.
    func discardImage(_ item: ScreenshotPlanItem) { discardImages([item]) }

    /// Keeps what's live for `items`.
    func discardImages(_ items: [ScreenshotPlanItem]) {
        uncheckedImages.subtract(items.map(\.id))
        screenshots.discard(items)
    }

    /// Whether Discard All has anything to discard: changes, images or
    /// extras.
    var canDiscardAll: Bool {
        !visibleChanges.isEmpty || !visibleImages.isEmpty || !visibleExtras.isEmpty
    }

    /// Discard All's part for images.
    func discardVisibleImages() {
        discardImages(visibleImages)
    }

    func undoImageDiscards() async {
        await screenshots.undoDiscards(appIDs: screenshotPlans.map(\.appID))
    }

    // MARK: - Pushing

    /// What Push Selected sends: the selected changes, and the checked
    /// images when some are unchecked.
    var selectedPushCount: Int {
        let images = hasPartialImageSelection ? checkedImages : []
        return pushCount(of: selectedPushableChanges, with: images) + counted(images)
    }

    /// The count Push n Selected shows: what it sends, or while nothing is
    /// singled out (it's disabled) every checked image.
    var selectedTitleCount: Int {
        selectedPushCount > 0 ? selectedPushCount : counted(checkedImages)
    }

    /// What Push All sends: every pushable change and image.
    var allPushCount: Int { pushCount(of: pushableChanges, with: pushableImages) + counted(pushableImages) }

    /// Push All sends only images: with nothing else for it, their version
    /// is a step of theirs.
    var pushesOnlyImages: Bool { allPushCount == counted(pushableImages) }

    /// How many changes `images` are (`ScreenshotPushPlan.countedItems`).
    private func counted(_ images: [ScreenshotPlanItem]) -> Int {
        let ids = Set(screenshotPlans.flatMap(\.countedItems).map(\.id))
        return images.count { ids.contains($0.id) }
    }

    /// "About 168 requests · 2 min · 5% of the hourly limit" for what Push
    /// All sends, or Push Selected when something is selected.
    var imagesEstimateText: String {
        let selected = !selection.isEmpty || hasPartialImageSelection
        let changes = selected ? selectedPushableChanges : pushableChanges
        let images = selected ? (hasPartialImageSelection ? checkedImages : []) : pushableImages
        let ids = Set(images.map(\.id))
        let groups = screenshotPlans.filter(\.canPush).flatMap(\.groups)
        let cost = PushCostEstimate(groups: groups) { ids.contains($0.id) }
        return cost.reviewText(otherRequests: PushEstimate(changes: changes).requestCount)
    }

    /// Starts the push of `changes` with the screenshots: every pushable
    /// image, or for Push Selected the checked ones when some are unchecked;
    /// none when `selectedImagesOnly` is nil. Images for a version App
    /// Store Connect doesn't have bring its creation along, and wait for it.
    func startPush(_ changes: [PendingChange], selectedImagesOnly: Bool?) {
        let images: [ScreenshotPlanItem] = switch selectedImagesOnly {
        case nil: []
        case true: hasPartialImageSelection ? checkedImages : []
        case false: pushableImages
        }
        let ids = Set(images.map(\.id))
        let plans = screenshotPlans.filter(\.canPush)
        let all = changes + creations(for: plans, sending: ids).filter { creation in !changes.contains { $0.id == creation.id } }
        // First: the images look for their version in it.
        if !all.isEmpty { startPush(all) }
        guard !ids.isEmpty else { return }
        uncheckedImages = []
        screenshots.push(plans, selection: ids)
    }

    /// "Create version 1.4" for each app with images that go in it.
    func creations(for plans: [ScreenshotPushPlan], sending ids: Set<ScreenshotPlanItem.ID>) -> [PendingChange] {
        plans.compactMap { plan in
            guard let version = plan.nextVersion,
                  plan.groups.contains(where: { group in group.waitsForVersion && group.items.contains { ids.contains($0.id) } })
            else { return nil }
            return queue.change(id: NewAppVersionChangeBuilder(appID: plan.appID).changeID(platform: version.platform))
        }
    }

    /// Loads the plans for the scope. `refreshCount` is Refresh's count.
    func loadScreenshotPlans(refreshCount: Int) async {
        await screenshots.loadPlans(selectedAppID: selectedAppID, allApps: scope == .allApps, refreshCount: refreshCount)
    }
}
