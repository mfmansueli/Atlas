//
//  ScreenshotSizeSwap.swift
//  Atlas
//

import Foundation

/// Apple Watch screenshots changing size in every language of a push, as one
/// thing: what goes up at the new size and what comes off at the old one,
/// counted together (README-DS §33). Review & Push shows it in one group
/// instead of a set per language and size. Derived from the plan's sets.
struct ScreenshotSizeSwap: Hashable, Sendable {
    /// How many screenshots one language has in it.
    struct Share: Hashable, Sendable {
        var locale: StoreLocale
        var count: Int
    }

    /// The screenshots of one size that go up, or come off.
    struct Side: Hashable, Sendable {
        var size: PixelSize
        var shares: [Share]
        /// What its thumbnail shows.
        var sample: ScreenshotPlanItem?

        var count: Int { shares.reduce(0) { $0 + $1.count } }
    }

    /// The languages' Apple Watch sets it's made of, as the plan has them.
    var groups: [ScreenshotPlanGroup]
    var newSize: PixelSize
    /// Nil when everything went up with an earlier push, and only the old
    /// size is left to take off.
    var adding: Side?
    /// The old size, and with one that was half pushed any other.
    var leaving: [Side]
    /// When it puts kept screenshots back: when they were kept.
    var restoredFrom: Date?
    /// App Store Connect has a set for each size, so nothing comes off before
    /// the new ones are there. Two sizes share the Ultra's set, where a full
    /// one has to make room first.
    var addsFirst: Bool

    var items: [ScreenshotPlanItem] { groups.flatMap(\.items) }

    var isRestore: Bool { restoredFrom != nil }

    /// Nil when `groups` leave no Apple Watch screenshots of another size
    /// behind.
    init?(_ groups: [ScreenshotPlanGroup]) {
        let watch = groups.filter { $0.displayType == .watch }
        let uploads = watch.flatMap(\.items).filter { !$0.content.isSetChange }
        let standing = watch.lazy.compactMap { $0.replacement?.liveSet?.screenshots.lazy.compactMap(\.pixelSize).first }.first
        guard let newSize = WatchSizeRule.sizeInUse(uploads.compactMap(\.pixelSize)) ?? standing else { return nil }
        let leaving = Self.leaving(from: watch)
        guard leaving.contains(where: { $0.size != newSize }) else { return nil }
        self.groups = watch
        self.newSize = newSize
        self.leaving = leaving
        adding = uploads.isEmpty ? nil : Side(
            size: newSize,
            shares: watch.compactMap { group in
                let count = group.items.count { !$0.content.isSetChange }
                return count == 0 ? nil : Share(locale: group.locale, count: count)
            },
            sample: uploads.first
        )
        restoredFrom = watch.lazy.compactMap(\.restoredFrom).first
        addsFirst = !uploads.isEmpty && watch.allSatisfy { $0.replacement != nil || $0.deleteCount == 0 }
    }

    /// What comes off, by size, the most first.
    private static func leaving(from groups: [ScreenshotPlanGroup]) -> [Side] {
        var sides: [Side] = []
        for group in groups {
            let old = group.items.filter { $0.content != .reorder }.compactMap { item in item.old.map { (shot: $0, item: item) } }
            let shots = old.map { (shot: $0.shot, item: ScreenshotPlanItem?.some($0.item)) } + group.extraLive.map { (shot: $0, item: nil) }
            for (size, shots) in Dictionary(grouping: shots, by: { $0.shot.pixelSize ?? group.watchType?.sizes.first }) {
                guard let size else { continue }
                let share = Share(locale: group.locale, count: shots.count)
                if let index = sides.firstIndex(where: { $0.size == size }) {
                    sides[index].shares.append(share)
                } else {
                    sides.append(Side(size: size, shares: [share], sample: shots.lazy.compactMap(\.item).first))
                }
            }
        }
        return sides.sorted { ($0.count, $0.size.width) > ($1.count, $1.size.width) }
    }
}
