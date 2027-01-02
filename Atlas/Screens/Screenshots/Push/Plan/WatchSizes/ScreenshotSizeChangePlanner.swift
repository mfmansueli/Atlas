//
//  ScreenshotSizeChangePlanner.swift
//  Atlas
//

import Foundation

/// What leaves a language's Apple Watch set when its screenshots change size.
/// App Store Connect has a set per size, so the new ones go in another set and
/// the old one loses the screenshots whose place they took: a group of its
/// own, sent after the new size's (`ScreenshotPlanGroup.replacement`), so a
/// failure never leaves the language without any. Pure.
struct ScreenshotSizeChangePlanner {
    struct Result {
        /// Nil when nothing leaves the set.
        var group: ScreenshotPlanGroup?
        /// What stays because the person discarded it, or because nothing
        /// takes its place.
        var kept: [ScreenshotPlanItem] = []
    }

    var input: ScreenshotPlanInput
    var locale: StoreLocale
    /// The size the language's screenshots have now.
    var watchType: WatchScreenshotType
    /// What goes in that size's set in the same push; nil when nothing does.
    var incoming: ScreenshotPlanGroup?
    /// What the language shows with no screenshots of its own, for one that
    /// goes back to having none: the primary language's set.
    var standIn: ScreenshotSetReplacement?

    /// The group that takes `shots` out of `liveSet`, a set of another size.
    /// `slotID` gives the deleted place one was in, and `restoredFrom` is set
    /// when they leave for screenshots put back.
    func leaving(
        _ shots: [LiveScreenshot], of liveSet: LiveScreenshotSet, restoredFrom: Date? = nil, slotID: (LiveScreenshot) -> String? = { _ in nil }
    ) -> Result {
        let ids = Set(shots.map(\.id))
        let items = liveSet.screenshots.enumerated().filter { ids.contains($0.element.id) }.map { index, shot in
            ScreenshotPlanItem(
                appID: input.appID, cell: ScreenshotCellKey(locale: locale.code, displayType: .watch, slot: index), slotName: "",
                content: .delete, old: shot,
                oldOrigin: ScreenshotHandPlanner.origin(of: shot, document: input.document, locale: locale.code, display: .watch),
                source: restoredFrom == nil ? .you : .restore, handSlotID: slotID(shot), watchType: liveSet.watchSetType
            )
        }
        let current = input.live.set(locale: locale.code, displayType: .watch, watchType: watchType)
        let isReplaced = current != nil || incoming?.items.contains { !$0.content.isSetChange } == true
        guard isReplaced || standIn != nil else { return Result(kept: items) }
        let leaving = items.filter { !input.state.isKept($0) }
        var result = Result(kept: items.filter(input.state.isKept))
        guard !leaving.isEmpty else { return result }
        result.group = ScreenshotPlanGroup(
            appID: input.appID, locale: locale, displayType: .watch, watchType: liveSet.watchSetType,
            localizationID: input.context.localizationID(for: locale, displayType: .watch), liveSet: liveSet, items: leaving,
            restoredFrom: restoredFrom, arrangement: [],
            replacement: isReplaced ? ScreenshotSetReplacement(
                groupID: ScreenshotPlanGroup.id(appID: input.appID, locale: locale, displayType: .watch, watchType: watchType), liveSet: current
            ) : standIn
        )
        return result
    }
}
