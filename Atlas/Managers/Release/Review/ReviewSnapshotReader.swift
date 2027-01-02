//
//  ReviewSnapshotReader.swift
//  Atlas
//

import Foundation

/// Reads `ReviewSnapshot`, its parts side by side: without the submissions
/// the sheet can't say what fits where, so that read has to work; any
/// other list that can't be read is named in `unread`.
struct ReviewSnapshotReader {
    let client: AppStoreConnectClient
    /// How many pages, and how many of a page's languages, go at a time.
    private static let pageWidth = 3

    /// `arrived` hears of each part as it's done, in no fixed order.
    func snapshot(
        appID: StoreApp.ID, platform: String?, ledger: PromotedPictureLedger, arrived: @escaping @Sendable (ReviewReadingStep) -> Void = { _ in }
    ) async throws -> ReviewSnapshot {
        var snapshot = ReviewSnapshot(platform: platform)
        let takesPages = snapshot.takesPages
        if !takesPages { arrived(.pages) }
        async let submissionsRead = submissionsAndLive(appID: appID, platform: platform, arrived: arrived)
        async let purchasesRead = purchases(appID: appID, ledger: ledger, arrived: arrived)
        async let pagesRead = takesPages ? pages(appID: appID, platform: platform, arrived: arrived) : nil
        async let extrasRead = extras(appID: appID, arrived: arrived)

        (snapshot.submissions, snapshot.liveVersion) = try await submissionsRead
        if let read = await purchasesRead {
            snapshot.purchases = read.purchases
            snapshot.approvedTypes = read.approvedTypes
            snapshot.replacedPictureIDs = read.replacedPictureIDs
            snapshot.names = read.names
        } else {
            snapshot.unread.insert(.purchases)
        }
        let extras = await extrasRead
        if let read = extras.messages { snapshot.messages = read } else { snapshot.unread.insert(.messages) }
        if let read = extras.artwork { snapshot.artwork = read } else { snapshot.unread.insert(.artwork) }
        guard let pages = await pagesRead else { return snapshot }
        if let read = pages.pages {
            snapshot.pages = read
            snapshot.names.merge(pages.names) { _, page in page }
        } else {
            snapshot.unread.insert(.pages)
        }
        if let read = pages.tests { snapshot.pageTests = read } else { snapshot.unread.insert(.pageTests) }
        return snapshot
    }

    // MARK: - The parts

    private func submissionsAndLive(
        appID: StoreApp.ID, platform: String?, arrived: @Sendable (ReviewReadingStep) -> Void
    ) async throws -> ([VersionSubmission], String?) {
        async let submissionsRead = submissions(appID: appID, platform: platform)
        async let live = liveVersion(appID: appID, platform: platform)
        let read = try await (submissionsRead, live)
        arrived(.submissions)
        return read
    }

    private func purchases(
        appID: StoreApp.ID, ledger: PromotedPictureLedger, arrived: @Sendable (ReviewReadingStep) -> Void
    ) async -> ReviewPurchaseReader.Result? {
        defer { arrived(.purchases) }
        return try? await ReviewPurchaseReader(client: client, ledger: ledger).purchases(appID: appID)
    }

    private func extras(
        appID: StoreApp.ID, arrived: @Sendable (ReviewReadingStep) -> Void
    ) async -> (messages: [ReviewMessage]?, artwork: [ReviewArtwork]?) {
        defer { arrived(.extras) }
        async let messages = try? client.reviewRetentionMessages(appID: appID)
        async let artwork = try? client.reviewArtwork(appID: appID)
        return await (messages, artwork)
    }

    /// Each list nil when it can't be read; the names are every page's, by
    /// each of its versions.
    private struct Pages {
        var pages: [ReviewPage]?
        var names: [ReviewItemPart: String] = [:]
        var tests: [ProductPageExperiment]?
    }

    private func pages(appID: StoreApp.ID, platform: String?, arrived: @Sendable (ReviewReadingStep) -> Void) async -> Pages? {
        defer { arrived(.pages) }
        async let pagesRead = try? client.customProductPages(appID: appID)
        async let testsRead = try? client.productPageExperiments(appID: appID)
        var read = Pages()
        if let pages = await pagesRead {
            for page in pages {
                for version in page.versions { read.names[ReviewItemPart(kind: .productPage, resourceID: version.id)] = page.name }
            }
            read.pages = await ready(pages)
        }
        read.tests = await testsRead?.filter { $0.isSubmittable && ($0.platform == nil || platform == nil || $0.platform == platform) }
        return read
    }

    /// Every submission that isn't finished, each with all that's in it.
    func submissions(appID: StoreApp.ID, platform: String?) async throws -> [VersionSubmission] {
        try await ConcurrentReads.map(client.openReviewSubmissions(appID: appID, platform: platform)) { resource in
            try await VersionSubmission(
                id: resource.id, state: resource.attributes.state ?? "", submitted: AppStoreConnectDate.date(resource.attributes.submittedDate),
                versionID: resource.relationshipID("appStoreVersionForReview"), items: client.reviewSubmissionItems(submissionID: resource.id)
            )
        }
    }

    /// The version on the App Store, which Apple tries things on that go
    /// without a version.
    private func liveVersion(appID: StoreApp.ID, platform: String?) async throws -> String? {
        let versions = try await client.appStoreVersionReleases(appID: appID).filter { platform == nil || $0.attributes.platform == platform }
        return versions.first { ReleaseVersion.liveStates.contains($0.attributes.state ?? "") }?.attributes.versionString
    }

    /// The pages with a version that can go, with what's in it.
    private func ready(_ pages: [ProductPage]) async -> [ReviewPage] {
        let open = pages.compactMap { page in
            page.editing.flatMap { version in
                version.state.isEditable ? ReviewPage(id: page.id, name: page.name, versionID: version.id, wasRejected: version.state == .rejected) : nil
            }
        }
        let read = try? await ConcurrentReads.map(open, width: Self.pageWidth) { page in
            var page = page
            if let localizations = try? await client.customProductPageLocalizations(versionID: page.versionID) {
                page.languages = localizations.count
                page.screenshots = try? await screenshots(of: localizations)
            }
            return page
        }
        return read ?? open
    }

    private func screenshots(of localizations: [ProductPageLocalization]) async throws -> Int {
        try await ConcurrentReads.map(localizations.filter { !$0.screenshotDisplayTypes.isEmpty }) { localization in
            try await client.customProductPageScreenshotSets(localizationID: localization.id, locale: localization.locale)
                .reduce(0) { $0 + $1.screenshots.count }
        }.reduce(0, +)
    }
}
