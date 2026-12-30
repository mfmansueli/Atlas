//
//  ReviewSender.swift
//  Atlas
//

import Foundation

/// Sends one review submission: finds the right draft or makes it, puts in
/// what goes, and submits it. Apple takes one submission with a version
/// and one without for each platform, so an open draft is always used
/// before another is made.
///
/// - What's in a draft and the person didn't see in the sheet stops it:
///   somebody added it meanwhile.
/// - What the person saw and left out is taken out of the draft.
/// - When App Store Connect refuses something, what this try added is taken
///   out again, and a draft it made is canceled. (Apple documents
///   `canceled` for a sent submission only; a draft that stays is empty and
///   the next Submit uses it.)
/// - When the connection fails, the draft stays: what's in it isn't added
///   twice.
struct ReviewSender {
    let client: AppStoreConnectClient

    private typealias Failure = SubmissionFailure

    /// The draft the plan goes into.
    private struct Draft {
        var id: String
        var items: [ReviewSubmissionItem] = []
        var isNew = false
        /// Back from App Review: it takes nothing new.
        var isReturned = false
    }

    func send(_ plan: SubmissionPlan) async throws {
        let parts = plan.orderedParts
        guard !parts.isEmpty else { return }
        guard parts.count <= SubmissionPlan.limit else {
            throw Failure(
                step: .tooMany,
                message: String(localized: "Apple takes \(SubmissionPlan.limit) things at once. Leave some for the next review.", comment: "kind:error")
            )
        }
        let submissions = try await Failure.at(.readSubmissions) {
            try await ReviewSnapshotReader(client: client).submissions(appID: plan.appID, platform: plan.platform)
        }
        // Before anything is written: is there a place for it?
        let existing = try Self.draft(for: plan, in: submissions)
        if let existing { try Self.checkStrangers(existing, plan: plan) }
        if let version = plan.version { try await prepare(version) }
        let draft: Draft
        if let existing {
            draft = existing
        } else {
            let id = try await Failure.at(.createSubmission) { try await client.createReviewSubmission(appID: plan.appID, platform: plan.platform) }
            draft = Draft(id: id, isNew: true)
        }
        if draft.isReturned {
            try await resubmit(draft.id, fixed: draft.items.filter { $0.state == .rejected }.map(\.id))
            return
        }
        try await leaveOut(plan, of: draft)
        try await add(parts, to: draft, others: submissions.filter { $0.isOpen && $0.id != draft.id })
    }

    /// Sends a submission App Review returned back to it, saying which of
    /// its items are fixed.
    func resubmit(_ id: VersionSubmission.ID, fixed itemIDs: [ReviewSubmissionItem.ID]) async throws {
        for itemID in itemIDs {
            // App Store Connect took a version again without this, so a
            // refusal here doesn't stop the rest.
            try? await client.updateReviewSubmissionItem(id: itemID, attribute: "resolved")
        }
        try await Failure.at(.send) { try await client.updateReviewSubmission(id: id, attribute: "submitted") }
    }

    // MARK: - Which draft

    /// The version's own draft, else an open one without a version, else
    /// nil: one is made.
    private static func draft(for plan: SubmissionPlan, in submissions: [VersionSubmission]) throws -> Draft? {
        if let version = plan.version, let own = submissions.first(where: { $0.versionID == version.id || $0.contains(version.part) }) {
            if own.isOpen { return Draft(id: own.id, items: own.activeItems) }
            if own.hasUnresolvedIssues { return Draft(id: own.id, items: own.activeItems, isReturned: true) }
            throw Failure(step: .alreadySent, message: String(localized: "Apple already has this version.", comment: "kind:error"))
        }
        let hasVersion = plan.version != nil
        guard !submissions.contains(where: { $0.takesPlace && ($0.versionID != nil) == hasVersion }) else {
            throw Failure(step: .placeTaken(withVersion: hasVersion), message: placeTakenText(withVersion: hasVersion))
        }
        let wanted = Set(plan.orderedParts)
        let open = submissions.filter { $0.isOpen && $0.versionID == nil }
        return open.max { $0.parts.intersection(wanted).count < $1.parts.intersection(wanted).count }.map { Draft(id: $0.id, items: $0.activeItems) }
    }

    private static func placeTakenText(withVersion: Bool) -> String {
        withVersion
            ? String(localized: "Apple already has a review with a version. This can go when it ends.", comment: "kind:error")
            : String(localized: "Apple already has a review without a version. This can go when it ends.", comment: "kind:error")
    }

    private static func checkStrangers(_ draft: Draft, plan: SubmissionPlan) throws {
        guard !draft.isReturned else { return }
        let known = plan.knownParts.union(plan.orderedParts)
        let strangers = draft.items.filter { !known.contains($0.part) }
        guard !strangers.isEmpty else { return }
        let names = strangers.map { $0.name ?? ReviewItemKind.otherName(relationship: "") }
        throw Failure(
            step: .someoneAdded(names),
            message: String(
                localized: "\(names.formatted(.list(type: .and))) was added to this review in App Store Connect. Check the list, then submit.",
                comment: "kind:error · Submit sheet"
            )
        )
    }

    // MARK: - The version

    /// The build, its encryption answer, and how it's released. A phased
    /// release left by an attempt that stopped halfway is read first: App
    /// Store Connect refuses a second one.
    private func prepare(_ version: SubmissionPlan.Version) async throws {
        if version.buildID != version.attachedBuildID {
            try await Failure.at(.attachBuild) { try await client.attachBuild(version.buildID, toVersion: version.id) }
        }
        if let uses = version.usesNonExemptEncryption {
            try await Failure.at(.encryption) { try await client.setUsesNonExemptEncryption(uses, buildID: version.buildID) }
        }
        try await Failure.at(.release) { try await client.setRelease(version.timing, versionID: version.id) }
        guard let isPhased = version.isPhased else { return }
        try await Failure.at(.phasedRelease) {
            let phasedID = try await client.phasedRelease(versionID: version.id)?.id
            if isPhased, phasedID == nil {
                try await client.createPhasedRelease(versionID: version.id)
            } else if !isPhased, let phasedID {
                try await client.deletePhasedRelease(id: phasedID)
            }
        }
    }

    // MARK: - What goes

    private func leaveOut(_ plan: SubmissionPlan, of draft: Draft) async throws {
        for item in draft.items where plan.leavesOut(item.part) {
            try await Failure.at(.remove(item.part)) { try await client.deleteReviewSubmissionItem(id: item.id) }
        }
    }

    private func add(_ parts: [ReviewItemPart], to draft: Draft, others: [VersionSubmission]) async throws {
        let present = Set(draft.items.map(\.part))
        var added: [String] = []
        do {
            // What Atlas can't make is only ever in a draft already.
            for part in parts where !present.contains(part) && part.kind.reference != nil {
                // In another draft: a thing goes in one at a time.
                for other in others {
                    guard let item = other.item(of: part) else { continue }
                    try await Failure.at(.remove(part)) { try await client.deleteReviewSubmissionItem(id: item.id) }
                }
                try await added.append(Failure.at(.add(part)) { try await client.addReviewSubmissionItem(part, submissionID: draft.id) })
            }
            try await Failure.at(.send) { try await client.updateReviewSubmission(id: draft.id, attribute: "submitted") }
        } catch var failure as SubmissionFailure {
            if failure.isRefusal {
                failure.leavesDraft = await !takeBack(added, from: draft)
            } else {
                failure.leavesDraft = true
            }
            throw failure
        }
        await cancelEmptied(others, without: Set(parts.filter { $0.kind.reference != nil }))
    }

    /// Takes out what this try added, and cancels the draft it made; true
    /// when nothing of it stays.
    private func takeBack(_ added: [String], from draft: Draft) async -> Bool {
        var isClean = true
        for id in added.reversed() {
            do {
                try await client.deleteReviewSubmissionItem(id: id)
            } catch {
                isClean = false
            }
        }
        if draft.isNew { try? await client.updateReviewSubmission(id: draft.id, attribute: "canceled") }
        return isClean
    }

    /// Drafts that only held what went in this one.
    private func cancelEmptied(_ others: [VersionSubmission], without parts: Set<ReviewItemPart>) async {
        for other in others where !other.activeItems.isEmpty && other.parts.isSubset(of: parts) {
            try? await client.updateReviewSubmission(id: other.id, attribute: "canceled")
        }
    }
}
