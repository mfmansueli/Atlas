//
//  ReviewSnapshotReader.swift
//  Atlas
//

import Foundation

/// Reads `ReviewSnapshot`: the submissions first (without them the sheet
/// can't say what fits where, so that read has to work), then what could
/// go. A list that can't be read is named in `unread`.
struct ReviewSnapshotReader {
    let client: AppStoreConnectClient

    func snapshot(appID: StoreApp.ID, platform: String?, ledger: PromotedPictureLedger) async throws -> ReviewSnapshot {
        var snapshot = ReviewSnapshot(platform: platform)
        snapshot.submissions = try await submissions(appID: appID, platform: platform)
        snapshot.liveVersion = try await liveVersion(appID: appID, platform: platform)
        async let purchases = try? ReviewPurchaseReader(client: client, ledger: ledger).purchases(appID: appID)
        async let messages = try? client.reviewRetentionMessages(appID: appID)
        async let artwork = try? client.reviewArtwork(appID: appID)
        if let read = await purchases {
            snapshot.purchases = read.purchases
            snapshot.approvedTypes = read.approvedTypes
            snapshot.replacedPictureIDs = read.replacedPictureIDs
            snapshot.names = read.names
        } else {
            snapshot.unread.insert(.purchases)
        }
        if let read = await messages { snapshot.messages = read } else { snapshot.unread.insert(.messages) }
        if let read = await artwork { snapshot.artwork = read } else { snapshot.unread.insert(.artwork) }
        guard snapshot.takesPages else { return snapshot }
        if let pages = try? await client.customProductPages(appID: appID) {
            for page in pages {
                for version in page.versions { snapshot.names[ReviewItemPart(kind: .productPage, resourceID: version.id)] = page.name }
            }
            snapshot.pages = await ready(pages)
        } else {
            snapshot.unread.insert(.pages)
        }
        if let read = try? await client.productPageExperiments(appID: appID) {
            snapshot.pageTests = read.filter { $0.isSubmittable && ($0.platform == nil || platform == nil || $0.platform == platform) }
        } else {
            snapshot.unread.insert(.pageTests)
        }
        return snapshot
    }

    /// Every submission that isn't finished, each with all that's in it.
    func submissions(appID: StoreApp.ID, platform: String?) async throws -> [VersionSubmission] {
        var submissions: [VersionSubmission] = []
        for resource in try await client.openReviewSubmissions(appID: appID, platform: platform) {
            let items = try await client.reviewSubmissionItems(submissionID: resource.id)
            let submission = VersionSubmission(
                id: resource.id, state: resource.attributes.state ?? "", submitted: AppStoreConnectDate.date(resource.attributes.submittedDate),
                versionID: resource.relationshipID("appStoreVersionForReview"), items: items
            )
            submissions.append(submission)
        }
        return submissions
    }

    /// The version on the App Store, which Apple tries things on that go
    /// without a version.
    private func liveVersion(appID: StoreApp.ID, platform: String?) async throws -> String? {
        let versions = try await client.appStoreVersionReleases(appID: appID).filter { platform == nil || $0.attributes.platform == platform }
        return versions.first { ReleaseVersion.liveStates.contains($0.attributes.state ?? "") }?.attributes.versionString
    }

    /// The pages with a version that can go, with what's in it.
    private func ready(_ pages: [ProductPage]) async -> [ReviewPage] {
        var submittable: [ReviewPage] = []
        for page in pages {
            guard let version = page.editing, version.state.isEditable else { continue }
            var ready = ReviewPage(id: page.id, name: page.name, versionID: version.id, wasRejected: version.state == .rejected)
            if let localizations = try? await client.customProductPageLocalizations(versionID: version.id) {
                ready.languages = localizations.count
                ready.screenshots = try? await screenshots(of: localizations)
            }
            submittable.append(ready)
        }
        return submittable
    }

    private func screenshots(of localizations: [ProductPageLocalization]) async throws -> Int {
        var count = 0
        for localization in localizations where !localization.screenshotDisplayTypes.isEmpty {
            let sets = try await client.customProductPageScreenshotSets(localizationID: localization.id, locale: localization.locale)
            count += sets.reduce(0) { $0 + $1.screenshots.count }
        }
        return count
    }
}
