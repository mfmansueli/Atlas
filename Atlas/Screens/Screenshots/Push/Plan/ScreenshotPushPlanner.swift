//
//  ScreenshotPushPlanner.swift
//  Atlas
//

import Foundation

/// Derives what a screenshot push would send: every localized render whose
/// key differs from what's live (unless it was discarded at that key), the
/// renders that fail a check, and restores queued for pinned locales. Pure
/// and thread-safe; the controller runs it off the main actor.
struct ScreenshotPushPlanner {
    func plan(_ input: ScreenshotPlanInput) -> ScreenshotPushPlan {
        let snapshot = input.snapshot
        let matrix = ScreenshotMatrixBuilder().build(snapshot)
        var plan = ScreenshotPushPlan.empty(
            appID: input.appID, appName: input.appName, version: input.context.version, primaryLocaleName: input.context.primaryLocale.name
        )
        // Blocked only when no device's screenshots can go: Mac's follow the
        // macOS version.
        let displays = Set(matrix.localizedCells.map(\.key.displayType))
        if let reason = input.context.versionBlock, displays.allSatisfy({ input.context.editBlock(for: $0) != nil }) {
            plan.blockedReason = reason
        }
        var groups = handGroups(input, matrix: matrix, snapshot: snapshot, plan: &plan)
        for cell in matrix.localizedCells where !matrix.isHandRow(locale: cell.key.locale, displayType: cell.key.displayType) {
            guard let locale = snapshot.locale(code: cell.key.locale) else { continue }
            if case let .failed(reason) = cell.state {
                plan.excluded.append(ScreenshotPlanExclusion(appID: input.appID, cell: cell.key, localeName: locale.name, failedCheck: reason))
                continue
            }
            guard cell.state == .notPushed, let job = cell.image.renderJob else { continue }
            let item = ScreenshotPlanItem(
                appID: input.appID, cell: cell.key, slotName: input.document.slotName(cell.key.slot, on: cell.key.displayType),
                content: .render(job), old: cell.live,
                oldOrigin: origin(of: cell.live, cell: cell.key, document: input.document), source: source(of: cell.caption)
            )
            if input.state.kept[cell.key] == job.key {
                plan.kept.append(item)
            } else if input.context.localizationID(for: locale, displayType: cell.key.displayType) == nil,
                      input.nextPage(for: locale, displayType: cell.key.displayType) == nil
            {
                plan.excluded.append(input.withoutPage(cell.key, locale: locale))
            } else {
                add(item, locale: locale, to: &groups, input: input)
            }
        }
        let restored = restoring(input)
        groups.merge(restored.groups) { $1 }
        plan.kept += restored.kept
        if plan.blockedReason == nil { exclude(fromBlockedVersions: &groups, plan: &plan, input: input) }
        let primary = input.context.primaryLocale.code
        plan.groups = groups.values.sorted { (order($0, primary: primary), sizeOrder($0)) < (order($1, primary: primary), sizeOrder($1)) }
        startNextVersion(in: &plan, input: input)
        return plan
    }

    /// What the queued restores change, set by set, and what the person left
    /// out of them. A language that had none of its own goes last: what
    /// Atlas put there since leaves once the primary language's are back.
    func restoring(_ input: ScreenshotPlanInput) -> (groups: [String: ScreenshotPlanGroup], kept: [ScreenshotPlanItem]) {
        let requests = input.state.restores.filter { $0.pinsLocale == false || input.document.scope.isPinned($0.locale) }
        var groups: [String: ScreenshotPlanGroup] = [:]
        var kept: [ScreenshotPlanItem] = []
        for request in requests.filter({ !$0.images.isEmpty }) + requests.filter(\.images.isEmpty) {
            guard let locale = input.locales.first(where: { $0.code == request.locale }) else { continue }
            addRestore(request, locale: locale, to: &groups, kept: &kept, input: input)
        }
        return (groups, kept)
    }

    /// The version open is on the App Store: its sets are what the next one
    /// starts with, and the push creates that one first. A language it
    /// doesn't have starts with its page, made after the version.
    private func startNextVersion(in plan: inout ScreenshotPushPlan, input: ScreenshotPlanInput) {
        guard input.context.startsNextVersion else { return }
        for index in plan.groups.indices {
            let group = plan.groups[index]
            plan.groups[index].waitsForVersion = input.context.followsVersion(group.displayType)
            plan.groups[index].waitsForPage = input.nextPage(for: group.locale, displayType: group.displayType)
        }
        guard plan.groups.contains(where: \.waitsForVersion) else { return }
        plan.nextVersion = input.nextVersion ?? input.context.suggestedNextVersion
    }

    /// Sets changed by hand, planned place by place.
    private func handGroups(
        _ input: ScreenshotPlanInput, matrix: ScreenshotMatrix, snapshot: ScreenshotsSnapshot, plan: inout ScreenshotPushPlan
    ) -> [String: ScreenshotPlanGroup] {
        let hand = ScreenshotHandPlanner().plan(input, matrix: matrix, snapshot: snapshot)
        plan.excluded += hand.excluded
        plan.kept += hand.kept
        return Dictionary(hand.groups.map { ($0.id, $0) }) { first, _ in first }
    }

    /// A device whose version can't change while another's can: its images
    /// wait, saying why, and the rest go.
    private func exclude(fromBlockedVersions groups: inout [String: ScreenshotPlanGroup], plan: inout ScreenshotPushPlan, input: ScreenshotPlanInput) {
        for (id, group) in groups {
            guard let reason = input.context.editBlock(for: group.displayType) else { continue }
            plan.excluded += group.items.map {
                ScreenshotPlanExclusion(appID: input.appID, cell: $0.cell, localeName: group.locale.name, failedCheck: reason)
            }
            groups[id] = nil
        }
    }

    private func add(_ item: ScreenshotPlanItem, locale: StoreLocale, to groups: inout [String: ScreenshotPlanGroup], input: ScreenshotPlanInput) {
        let display = item.cell.displayType
        let watchType = input.watchType(for: locale, displayType: display)
        let id = ScreenshotPlanGroup.id(appID: input.appID, locale: locale, displayType: display, watchType: watchType)
        groups[id, default: ScreenshotPlanGroup(
            appID: input.appID, locale: locale, displayType: display, watchType: watchType,
            localizationID: input.context.localizationID(for: locale, displayType: display),
            liveSet: input.live.set(locale: locale.code, displayType: display, watchType: watchType),
            emptySetID: input.live.emptySet(locale: locale.code, displayType: display, watchType: watchType)?.id, items: [],
            previews: input.live.previews(locale: locale.code, displayType: display),
            hasOtherSize: !input.live.otherWatchSets(locale: locale.code, than: watchType).isEmpty
        )].items.append(item)
    }

    /// A restore's images, set by set: kept Apple Watch screenshots go back
    /// in the set of their size, and what Atlas put in another size's since
    /// then leaves it after.
    private func addRestore(
        _ request: ScreenshotRestoreRequest,
        locale: StoreLocale,
        to groups: inout [String: ScreenshotPlanGroup],
        kept: inout [ScreenshotPlanItem],
        input: ScreenshotPlanInput
    ) {
        let restoring = ScreenshotRestorePlanner(input: input, request: request, locale: locale)
        for display in ScreenshotDisplayType.studio {
            let images = Dictionary(grouping: request.images.filter { $0.displayType == display }, by: \.watchSetType)
            for (watchType, images) in images {
                let result = restoring.plan(images, watchType: watchType)
                kept += result.kept
                if let group = result.group { groups[group.id] = group }
            }
        }
        let sizes = request.watchTypes ?? request.images.compactMap(\.watchSetType)
        guard let size = sizes.first else { return }
        let planner = ScreenshotSizeChangePlanner(
            input: input, locale: locale, watchType: size,
            incoming: groups[ScreenshotPlanGroup.id(appID: input.appID, locale: locale, displayType: .watch, watchType: size)],
            standIn: request.images.isEmpty ? primarySet(of: size, in: groups, input: input) : nil
        )
        for liveSet in input.live.otherWatchSets(locale: locale.code, than: size) {
            guard let type = liveSet.watchSetType, !sizes.contains(type) else { continue }
            let shots = liveSet.screenshots.filter { input.document.isFromAtlas($0, locale: locale.code, displayType: .watch) }
            let leaving = planner.leaving(shots, of: liveSet, restoredFrom: request.backupDate)
            kept += leaving.kept
            if let group = leaving.group { groups[group.id] = group }
        }
    }

    /// The primary language's Apple Watch set of `size`, which a language
    /// without its own shows: nil when it has none and gets none.
    private func primarySet(of size: WatchScreenshotType, in groups: [String: ScreenshotPlanGroup], input: ScreenshotPlanInput) -> ScreenshotSetReplacement? {
        let primary = input.context.primaryLocale
        let id = ScreenshotPlanGroup.id(appID: input.appID, locale: primary, displayType: .watch, watchType: size)
        let live = input.live.set(locale: primary.code, displayType: .watch, watchType: size)
        guard live != nil || groups[id]?.items.contains(where: { !$0.content.isSetChange }) == true else { return nil }
        return ScreenshotSetReplacement(groupID: id, liveSet: live)
    }

    /// Who made the image's change: an assistant whose caption proposal was
    /// accepted, machine translation, or you.
    private func source(of caption: ScreenshotCaption?) -> ChangeSource {
        ScreenshotHandPlanner.source(of: caption)
    }

    /// A live screenshot Atlas pushed is "from the template".
    private func origin(of live: LiveScreenshot?, cell: ScreenshotCellKey, document: ScreenshotsDocument) -> ScreenshotBackupOrigin {
        guard let live, let pushed = document.pushedRender(for: cell), pushed.checksum == live.checksum else { return .uploadedByHand }
        return .template
    }

    /// iPhone, iPad, Apple Watch, then Apple Vision Pro; the primary locale
    /// first, then by name.
    private func order(_ group: ScreenshotPlanGroup, primary: String) -> String {
        let display = ScreenshotDisplayType.studio.firstIndex(of: group.displayType) ?? 9
        return "\(display)|\(group.locale.code == primary ? 0 : 1)|\(group.locale.name)"
    }

    /// A language's two Apple Watch sets: the old size's after the one that
    /// takes its place.
    private func sizeOrder(_ group: ScreenshotPlanGroup) -> Int {
        let size = group.watchType.flatMap(WatchScreenshotType.allCases.firstIndex(of:)) ?? 0
        return group.replacement == nil ? size : size + WatchScreenshotType.allCases.count
    }
}
