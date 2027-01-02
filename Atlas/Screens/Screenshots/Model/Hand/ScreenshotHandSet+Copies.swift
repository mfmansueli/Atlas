//
//  ScreenshotHandSet+Copies.swift
//  Atlas
//

import Foundation

// App Store Connect copies a version's screenshots into the next one under
// other IDs. A set changed by hand remembers the live ones it keeps by ID, so
// it finds their copies: without them the places would be empty, and the next
// push would plan to delete what the person kept.
extension ScreenshotHandSet {
    /// The set with each live screenshot that isn't in `liveSets` any more
    /// replaced by its copy there: the same file, or, when App Store Connect
    /// gives no checksum and none of the set's are there, the same name. One
    /// with no copy stays as it was.
    func followingCopies(in liveSets: [LiveScreenshotSet]) -> ScreenshotHandSet {
        let shots = liveSets.flatMap(\.screenshots)
        let ids = Set(shots.map(\.id))
        let started = slots.compactMap(\.base?.liveID)
        guard !shots.isEmpty, started.contains(where: { !ids.contains($0) }) else { return self }
        let isAnotherVersion = !started.contains(where: ids.contains)
        var claimed = Set(started).intersection(ids)
        var copy = self
        // The places that still show theirs choose first.
        let order = slots.indices.filter { !slots[$0].isChanged } + slots.indices.filter { slots[$0].isChanged }
        for index in order {
            guard case let .live(id, fileName, checksum) = slots[index].base, !ids.contains(id) else { continue }
            let found = shots.first { shot in
                guard !claimed.contains(shot.id) else { return false }
                if let checksum, let other = shot.checksum { return checksum == other }
                return isAnotherVersion && !fileName.isEmpty && fileName == shot.fileName
            }
            guard let found else { continue }
            claimed.insert(found.id)
            copy.slots[index].base = .live(id: found.id, fileName: found.fileName, checksum: found.checksum)
        }
        return copy
    }
}
