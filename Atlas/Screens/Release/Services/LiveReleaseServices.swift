//
//  LiveReleaseServices.swift
//  Atlas
//

import Foundation

/// The real `ReleaseServices`, backed by App Store Connect. Each write is
/// one request, in the order App Store Connect needs them; the first one
/// it refuses stops the rest and is what the sheet shows.
@MainActor
struct LiveReleaseServices: ReleaseServices {
    let client: AppStoreConnectClient
    /// Between two looks at a submission Apple is taking out, and how many.
    var cancelCheckInterval: Duration = .seconds(2)
    var cancelCheckCount = 10

    // MARK: - Reading

    func status(for app: StoreApp, platform: String?) async throws -> ReleaseStatus? {
        let versions = try await client.appStoreVersionReleases(appID: app.id)
        guard let resource = Self.followed(versions, platform: platform) else { return nil }
        let attributes = resource.attributes
        let version = ReleaseVersion(
            id: resource.id, versionString: attributes.versionString, platform: attributes.platform, state: attributes.state ?? "",
            timing: ReleaseTiming(releaseType: attributes.releaseType, earliestReleaseDate: AppStoreConnectDate.date(attributes.earliestReleaseDate))
        )
        var status = ReleaseStatus(version: version)
        // Everything about the version at once. Until its phased release is
        // read, one that's rolling out looks like one that's out.
        let (isBeforeReview, looksLive) = (status.phase == .prepare || status.phase == .rejected, status.phase == .live)
        async let phased = client.phasedRelease(versionID: version.id)
        async let attached = client.versionBuild(versionID: version.id)
        async let preparation = isBeforeReview ? preparation(of: version, for: app) : nil
        async let submitted = looksLive ? nil : submission(versionID: version.id, platform: version.platform, appID: app.id)
        status.phased = try await phased.map(Self.phased)
        status.attachedBuildID = try await attached?.id
        if let read = try await preparation {
            status.builds = read.builds
            status.uploads = read.uploads
            status.isReviewInformationComplete = read.isReviewInformationComplete
        }
        status.submission = try await submitted
        if looksLive, status.phase != .live {
            status.submission = try await submission(versionID: version.id, platform: version.platform, appID: app.id)
        }
        if status.phase == .pendingDeveloperRelease || status.phase == .pendingAppleRelease, status.submission == nil {
            // Finished: only what was approved with it is worth telling, so
            // a read that fails says nothing.
            let complete = await (try? client.completeReviewSubmissions(appID: app.id, platform: version.platform)) ?? []
            status.submission = await submission(versionID: version.id, in: complete)
        }
        status.isFirstVersion = Self.isFirst(resource, among: versions)
        return status
    }

    /// What only a version that isn't sent yet has.
    private struct Preparation: Sendable {
        var builds: [ReleaseBuild]
        var uploads: [BuildUpload]?
        var isReviewInformationComplete: Bool
    }

    private func preparation(of version: ReleaseVersion, for app: StoreApp) async throws -> Preparation {
        async let uploads = uploads(for: app, versionString: version.versionString, platform: version.platform)
        async let builds = client.builds(appID: app.id, versionString: version.versionString, platform: version.platform)
        async let detail = client.appStoreReviewDetail(versionID: version.id)
        return try await Preparation(
            builds: builds.map(Self.build), uploads: uploads,
            isReviewInformationComplete: detail.map { AppInformationContentLoader.review($0.attributes).isComplete } ?? false
        )
    }

    func review(
        for app: StoreApp, platform: String?, arrived: @escaping @Sendable (ReviewReadingStep) -> Void
    ) async throws -> ReviewSnapshot {
        try await ReviewSnapshotReader(client: client).snapshot(appID: app.id, platform: platform, ledger: .shared, arrived: arrived)
    }

    func review(for app: StoreApp, platform: String?) async throws -> ReviewSnapshot {
        try await review(for: app, platform: platform) { _ in }
    }

    /// No other version of its platform was ever on the App Store: it can't
    /// be released a few people at a time.
    static func isFirst(
        _ version: AppStoreConnectResource<AppStoreVersionReleaseAttributes>, among versions: [AppStoreConnectResource<AppStoreVersionReleaseAttributes>]
    ) -> Bool {
        let released = ReleaseVersion.liveStates.union(retiredStates)
        return !versions.contains { other in
            other.id != version.id && other.attributes.platform == version.attributes.platform && released.contains(other.attributes.state ?? "")
        }
    }

    /// The version's builds, as the Submit sheet reads them, and the one
    /// attached to it.
    func builds(for app: StoreApp, versionID: String, versionString: String, platform: String?) async throws -> ReleaseVersionBuilds {
        let builds = try await client.builds(appID: app.id, versionString: versionString, platform: platform).map(Self.build)
        let attached = try await client.versionBuild(versionID: versionID)
        return ReleaseVersionBuilds(builds: builds, attachedBuildID: attached?.id, attachedBuildNumber: attached?.attributes.version)
    }

    /// A key's role may not read them (Apple doesn't say which can), and
    /// nobody asked for them: what fails here is never an error.
    func uploads(for app: StoreApp, versionString: String, platform: String?) async -> [BuildUpload]? {
        try? await client.buildUploads(appID: app.id, versionString: versionString, platform: platform).compactMap(Self.upload)
    }

    /// The submission the version is in, with everything in it.
    private func submission(versionID: String, platform: String?, appID: String) async throws -> VersionSubmission? {
        try await submission(versionID: versionID, in: client.openReviewSubmissions(appID: appID, platform: platform))
    }

    private func submission(
        versionID: String, in submissions: [AppInformationResourceDocument<ReviewSubmissionAttributes>.Resource]
    ) async -> VersionSubmission? {
        guard let found = submissions.first(where: { $0.relationshipID("appStoreVersionForReview") == versionID }) else { return nil }
        let items = await (try? client.reviewSubmissionItems(submissionID: found.id)) ?? []
        return VersionSubmission(
            id: found.id, state: found.attributes.state ?? "", submitted: AppStoreConnectDate.date(found.attributes.submittedDate),
            versionID: versionID, items: items
        )
    }

    /// The version to follow: one on its way first, then one being
    /// prepared, then the one on the App Store; of `platform` when the
    /// app has versions for it.
    static func followed(
        _ versions: [AppStoreConnectResource<AppStoreVersionReleaseAttributes>], platform: String?
    ) -> AppStoreConnectResource<AppStoreVersionReleaseAttributes>? {
        let ofPlatform = versions.filter { $0.attributes.platform == platform }
        let candidates = platform == nil || ofPlatform.isEmpty ? versions : ofPlatform
        func rank(_ resource: AppStoreConnectResource<AppStoreVersionReleaseAttributes>) -> Int {
            let phase = ReleasePhase(state: resource.attributes.state ?? "", phased: nil)
            let state = resource.attributes.state ?? ""
            if phase.isInFlight { return 0 }
            if phase == .rejected || phase == .prepare, !Self.retiredStates.contains(state) { return 1 }
            return ReleaseVersion.liveStates.contains(state) ? 2 : 3
        }
        return candidates.min { lhs, rhs in
            let (left, right) = (rank(lhs), rank(rhs))
            return left == right ? (lhs.attributes.createdDate ?? "") > (rhs.attributes.createdDate ?? "") : left < right
        }
    }

    /// Versions that are over: nothing to submit or follow.
    private static let retiredStates: Set<String> = [
        "REPLACED_WITH_NEW_VERSION", "REMOVED_FROM_SALE", "DEVELOPER_REMOVED_FROM_SALE", "NOT_APPLICABLE",
    ]

    static func build(_ resource: AppStoreConnectResource<BuildAttributes>) -> ReleaseBuild {
        ReleaseBuild(
            id: resource.id,
            number: resource.attributes.version ?? "",
            uploaded: AppStoreConnectDate.date(resource.attributes.uploadedDate),
            processing: ReleaseBuild.Processing(rawValue: resource.attributes.processingState ?? "") ?? .processing,
            isExpired: resource.attributes.expired ?? false,
            usesNonExemptEncryption: resource.attributes.usesNonExemptEncryption,
            isTestFlightOnly: resource.attributes.buildAudienceType == "INTERNAL_ONLY"
        )
    }

    /// Nil for a state this version of Atlas doesn't know.
    static func upload(_ resource: AppInformationResourceDocument<BuildUploadAttributes>.Resource) -> BuildUpload? {
        let attributes = resource.attributes
        guard let state = attributes.state?.state.flatMap(BuildUpload.State.init(rawValue:)) else { return nil }
        func reasons(_ details: [BuildUploadAttributes.Detail]?) -> [BuildUploadReason] {
            (details ?? []).map { BuildUploadReason(code: $0.code, description: $0.description) }
        }
        return BuildUpload(
            id: resource.id, number: attributes.cfBundleVersion ?? "", created: AppStoreConnectDate.date(attributes.createdDate),
            uploaded: AppStoreConnectDate.date(attributes.uploadedDate), state: state,
            errors: reasons(attributes.state?.errors), warnings: reasons(attributes.state?.warnings), infos: reasons(attributes.state?.infos),
            buildID: resource.relationshipID("build")
        )
    }

    static func phased(_ resource: AppInformationResourceDocument<PhasedReleaseAttributes>.Resource) -> PhasedRelease {
        PhasedRelease(
            id: resource.id,
            state: PhasedRelease.State(rawValue: resource.attributes.phasedReleaseState ?? "") ?? .inactive,
            day: resource.attributes.currentDayNumber ?? 0,
            startDate: AppStoreConnectDate.date(resource.attributes.startDate)
        )
    }

    // MARK: - Writing

    func submit(_ plan: SubmissionPlan) async throws {
        try await ReviewSender(client: client).send(plan)
    }

    func takeOut(_ itemID: ReviewSubmissionItem.ID) async throws {
        try await client.updateReviewSubmissionItem(id: itemID, attribute: "removed")
    }

    /// App Store Connect answers at once and takes the submission out after
    /// (`CANCELING`), so this waits for it a little: read straight away, the
    /// version still said Waiting for Review. A look that fails doesn't
    /// undo what was canceled, so it's not an error here.
    func cancelSubmission(_ id: VersionSubmission.ID) async throws {
        try await client.updateReviewSubmission(id: id, attribute: "canceled")
        for _ in 0..<cancelCheckCount {
            guard let state = try? await client.reviewSubmissionState(id: id), state == "CANCELING" else { return }
            try? await Task.sleep(for: cancelCheckInterval)
        }
    }

    func resubmit(_ id: VersionSubmission.ID, fixed itemIDs: [ReviewSubmissionItem.ID]) async throws {
        try await ReviewSender(client: client).resubmit(id, fixed: itemIDs)
    }

    func release(versionID: String) async throws {
        try await client.requestRelease(versionID: versionID)
    }

    func setPhasedRelease(_ id: PhasedRelease.ID, to state: PhasedRelease.State) async throws {
        try await client.setPhasedRelease(id: id, state: state)
    }
}
