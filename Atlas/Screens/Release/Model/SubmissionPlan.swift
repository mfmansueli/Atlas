//
//  SubmissionPlan.swift
//  Atlas
//

import Foundation

/// What Submit for Review sends: the version with its build, encryption
/// answer and release when it goes, and everything that goes with it (or
/// goes without one). The phased release and the submissions are read from
/// App Store Connect while submitting, not carried here: an attempt that
/// stopped halfway may have made them.
struct SubmissionPlan: Hashable, Sendable {
    struct Version: Hashable, Sendable {
        var id: String
        var buildID: String
        /// The build attached now; a different one is attached first.
        var attachedBuildID: String?
        /// The answer to write on the build; nil leaves what it has.
        var usesNonExemptEncryption: Bool?
        var timing: ReleaseTiming
        /// A few people at a time; nil for an app's first version, which
        /// can't: nothing is sent then.
        var isPhased: Bool?

        var part: ReviewItemPart { ReviewItemPart(kind: .version, resourceID: id) }
    }

    /// Apple's most items in one submission.
    static let limit = 200

    var appID: StoreApp.ID
    var platform: String?
    /// Nil when what goes doesn't need a version.
    var version: Version?
    /// Everything besides the version.
    var parts: [ReviewItemPart] = []
    /// Everything the person saw in the sheet, left out too: what's in a
    /// draft and isn't here was added by somebody else meanwhile.
    var knownParts: Set<ReviewItemPart> = []

    /// Each once, in the order App Store Connect needs them: the version,
    /// a group before its subscriptions.
    var orderedParts: [ReviewItemPart] {
        var seen: Set<ReviewItemPart> = []
        return ((version.map { [$0.part] } ?? []) + parts)
            .enumerated()
            .sorted { ($0.element.kind.order, $0.offset) < ($1.element.kind.order, $1.offset) }
            .map(\.element)
            .filter { seen.insert($0).inserted }
    }

    /// What Atlas may take out of a draft: shown, and not going.
    func leavesOut(_ part: ReviewItemPart) -> Bool {
        knownParts.contains(part) && !orderedParts.contains(part)
    }
}
