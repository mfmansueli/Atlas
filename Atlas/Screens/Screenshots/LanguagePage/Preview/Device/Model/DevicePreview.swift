//
//  DevicePreview.swift
//  Atlas
//

import Foundation

/// The pages Preview draws for an app without an iPhone version: as App
/// Store Connect has it now, as it is after the push, and what changes
/// between them. Worked out from values, so nothing is read or asked here.
struct DevicePreview: Hashable, Sendable {
    /// A language's screenshots on the device: the ones App Store Connect
    /// has and the ones the Screenshots page lists.
    struct Shots: Hashable, Sendable {
        var live: [LiveScreenshot] = []
        var cells: [ScreenshotCell] = []

        /// The cells in the order the push leaves them, with the live
        /// screenshots the page doesn't list after them.
        var afterPush: [(image: CellImageSource, isNew: Bool, liveID: String?)] {
            let kept = cells.filter { $0.state != .willBeDeleted }.compactMap { cell in
                if cell.state.isPending, cell.image != .none { return (cell.image, true, cell.live?.id) }
                if Self.isOnTheStore(cell) { return (cell.image, false, cell.live?.id) }
                return cell.live.map { (CellImageSource.live($0), false, $0.id) }
            }
            let listed = Set(cells.compactMap { $0.live?.id })
            return kept + live.filter { !listed.contains($0.id) }.map { (.live($0), false, $0.id) }
        }

        /// What App Store Connect has, drawn from this Mac where it's the
        /// same image.
        var now: [CellImageSource] {
            live.map { shot in
                cells.first { $0.live?.id == shot.id && Self.isOnTheStore($0) }?.image ?? .live(shot)
            }
        }

        private static func isOnTheStore(_ cell: ScreenshotCell) -> Bool {
            [.live, .uploadedByHand, .restored].contains(cell.state) && cell.image != .none
        }
    }

    let now: DevicePage
    let after: DevicePage
    let changes: DevicePreviewChanges

    /// - Parameters:
    ///   - own: the language's screenshots.
    ///   - primary: the primary language's, which fill in when it has none.
    ///   - texts: the texts App Store Connect has.
    ///   - waiting: the texts that wait in Review & Push.
    ///   - hasOnlyNewCaption: whether a screenshot's caption is all that
    ///     changed since it was pushed.
    init(
        own: Shots, primary: Shots, texts: DevicePageTexts, waiting: [ListingField: String],
        hasOnlyNewCaption: (ScreenshotCell) -> Bool = { _ in false }
    ) {
        let borrowsNow = own.live.isEmpty
        let borrowsAfter = own.afterPush.isEmpty
        let nowImages = borrowsNow ? primary.now : own.now
        let afterShots = borrowsAfter ? primary.afterPush : own.afterPush
        let afterTexts = texts.applying(waiting)
        now = DevicePage(
            texts: texts, shots: nowImages.enumerated().map { DevicePageShot(position: $0.offset + 1, image: $0.element) },
            isBorrowed: borrowsNow && !nowImages.isEmpty
        )
        after = DevicePage(
            texts: afterTexts,
            shots: afterShots.enumerated().map { DevicePageShot(position: $0.offset + 1, image: $0.element.image, isNew: $0.element.isNew) },
            isBorrowed: borrowsAfter && !afterShots.isEmpty
        )
        changes = Self.changes(
            live: borrowsNow ? primary.live : own.live, after: afterShots, from: texts, to: afterTexts,
            captioned: (borrowsAfter ? primary : own).cells.filter { $0.state.isPending && hasOnlyNewCaption($0) }.map(\.image)
        )
    }

    private static func changes(
        live: [LiveScreenshot], after: [(image: CellImageSource, isNew: Bool, liveID: String?)],
        from texts: DevicePageTexts, to afterTexts: DevicePageTexts, captioned: [CellImageSource]
    ) -> DevicePreviewChanges {
        var changes = DevicePreviewChanges()
        changes.newShots = after.count(where: \.isNew)
        if changes.newShots == 1, let index = after.firstIndex(where: \.isNew), captioned.contains(after[index].image) {
            changes.captionShot = index + 1
        }
        let left = Set(after.compactMap(\.liveID))
        changes.removedShots = live.count { !left.contains($0.id) }
        let kept = after.filter { !$0.isNew }.compactMap(\.liveID)
        changes.isReordered = kept != live.map(\.id).filter(Set(kept).contains)
        changes.texts = DevicePageTexts.fields.filter { texts[$0] != afterTexts[$0] }
        return changes
    }

    /// Something waits in Review & Push: Now · After the Push shows.
    var hasChanges: Bool { !changes.isEmpty }

    func page(_ side: DevicePreviewSide) -> DevicePage {
        side == .now && hasChanges ? now : after
    }

    /// Every image the two pages draw, After the Push's first.
    var images: [CellImageSource] {
        var seen: Set<CellImageSource> = []
        return (after.shots + now.shots).map(\.image).filter { seen.insert($0).inserted }
    }
}
