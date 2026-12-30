//
//  AppPreviewSetPush+NextVersion.swift
//  Atlas
//

import Foundation

// App Previews changed by hand for the next version: App Store Connect
// copies the ones of the version before into it, under other IDs. The same
// places are kept, replaced, deleted and put in order there, and the
// version people see keeps its own.
extension AppPreviewSetPush.Content {
    typealias Original = AppPreviewSetPush.Original

    /// The IDs the change names itself.
    var knownIDs: Set<String> {
        Set((originals ?? []).map(\.id)).union(slots.compactMap(\.liveID)).union(deletedIDs)
    }

    /// The same change to the set that has `live` now. Nil when that isn't
    /// a copy of the one it was made for. `canBeDeleted`: a push that
    /// stopped may have deleted some of what the change deletes.
    func carried(onto live: [Original], canBeDeleted: Bool = false) -> Self? {
        guard isFromVersionBefore == true, let originals else { return self }
        let known = Set(live.map(\.id))
        if !originals.isEmpty, originals.allSatisfy({ known.contains($0.id) }) { return self }
        guard let new = copies(of: originals, in: live, canBeDeleted: canBeDeleted) else { return nil }
        var carried = self
        carried.slots = slots.map { slot in
            var slot = slot
            slot.liveID = slot.liveID.map { new[$0] ?? $0 }
            slot.replacesID = slot.replacesID.map { new[$0] ?? $0 }
            return slot
        }
        carried.deletedIDs = deletedIDs.map { new[$0] ?? $0 }
        carried.originals = live
        carried.isFromVersionBefore = nil
        return carried
    }

    /// Each original's copy in `live`, by ID: the same ones in the same
    /// order. Missing ones are what a push that stopped deleted, which it
    /// does from the last of `deletedIDs`.
    private func copies(of originals: [Original], in live: [Original], canBeDeleted: Bool) -> [String: String]? {
        let missing = originals.count - live.count
        let deleted = deletedIDs.filter { id in originals.contains { $0.id == id } }
        guard missing >= 0, missing <= (canBeDeleted ? deleted.count : 0) else { return nil }
        let gone = Set(deleted.suffix(missing))
        let left = originals.filter { !gone.contains($0.id) }
        guard zip(left, live).allSatisfy(Self.isSame) else { return nil }
        return Dictionary(zip(left, live).map { ($0.id, $1.id) }) { first, _ in first }
    }

    private static func isSame(_ original: Original, _ copy: Original) -> Bool {
        original.fileName.isEmpty || copy.fileName.isEmpty || original.fileName == copy.fileName
    }
}
