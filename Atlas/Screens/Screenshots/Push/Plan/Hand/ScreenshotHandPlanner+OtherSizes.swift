//
//  ScreenshotHandPlanner+OtherSizes.swift
//  Atlas
//

import Foundation

// Apple Watch screenshots changed to another size by hand: what the person
// deleted or replaced leaves the set of the old size. A screenshot the set
// keeps stays there, and so does one it never listed.
extension ScreenshotHandPlanner {
    func planOtherSizes(
        _ set: ScreenshotHandSet, locale: StoreLocale, input: ScreenshotPlanInput, matrix: ScreenshotMatrix, into result: inout Result
    ) {
        let display = set.displayType
        guard let watchType = input.watchType(for: locale, displayType: display) else { return }
        let groupID = ScreenshotPlanGroup.id(appID: input.appID, locale: locale, displayType: display, watchType: watchType)
        let planner = ScreenshotSizeChangePlanner(
            input: input, locale: locale, watchType: watchType, incoming: result.groups.first { $0.id == groupID }
        )
        let row = matrix.row(locale: locale.code, displayType: display)
        for liveSet in input.document.otherLiveSets(locale: locale.code, displayType: display, in: input.live) {
            let shots = givenUp(in: liveSet, by: set, row: row, document: input.document)
            let leaving = planner.leaving(shots, of: liveSet) { shot in
                Self.deletedSlotID(for: shot, in: matrix, locale: locale.code, display: display)
            }
            result.kept += leaving.kept
            if let group = leaving.group { result.groups.append(group) }
        }
    }

    /// The screenshots of `liveSet` whose place was deleted or replaced. In a
    /// language Atlas makes screenshots for, its renders are the places'.
    private func givenUp(
        in liveSet: LiveScreenshotSet, by set: ScreenshotHandSet, row: [ScreenshotCell], document: ScreenshotsDocument
    ) -> [LiveScreenshot] {
        let hasTemplatePlaces = document.rendersByTemplate(locale: set.locale, displayType: set.displayType)
            && set.slots.contains { $0.base?.templateSlot != nil }
        let shown = Set(row.compactMap { ScreenshotMatrixBuilder.liveMatch(for: $0, in: liveSet, document: document, claimed: [])?.id })
        return liveSet.screenshots.filter { shot in
            guard !shown.contains(shot.id) else { return false }
            return set.gaveUp(shot)
                || hasTemplatePlaces && Self.origin(of: shot, document: document, locale: set.locale, display: set.displayType) == .template
        }
    }
}
