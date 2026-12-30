//
//  ScreenshotPushEnvironment.swift
//  Atlas
//

import Foundation

/// What a screenshot push runs against: the transport, where replaced
/// screenshots are kept, how an image's PNG is made, the hourly budget and
/// the clock. Tests swap every part.
struct ScreenshotPushEnvironment {
    var transport: any ScreenshotUploadTransport
    /// The app's App Asset Library, where iPhone Duo's screenshots go; nil
    /// keeps every set of the old type.
    var library: (any AssetLibraryPushing)?
    /// The end of a library image's name, which Apple takes once.
    var nameSuffix: @Sendable () -> String = { String(UUID().uuidString.prefix(4)) }
    var backups: any ScreenshotBackupStore
    /// The PNG an image uploads: a render at full size, or a kept file.
    var imageData: @MainActor (ScreenshotPlanItem) async throws -> Data
    /// A live screenshot's file, kept before the push deletes it.
    var liveData: @MainActor (LiveScreenshot) async throws -> Data
    var rate: RequestRateTracker
    var now: () -> Date = { .now }
    /// Waits while the push is paused; tests return at once.
    var sleep: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    /// Sets uploaded at the same time; each set's images go one by one.
    var concurrentSets = 6
    /// How many times, and how far apart, a finished set's new images are
    /// checked before what they replace is deleted.
    var deliveryChecks = 20
    var deliveryInterval: Duration = .seconds(3)
    /// The version a push makes for its images, once it's there; throws why
    /// it isn't (`PushController.versionForImages`).
    var nextVersion: @MainActor (StoreApp.ID, NewAppVersion) async throws -> MadeAppStoreVersion = { _, version in
        throw QueuedVersionPlaceholder.NotCreated(versionString: version.versionString)
    }

    /// Waits for a new language's page the same push makes in that version;
    /// false when it isn't there (`PushController.pageForImages`).
    var nextPage: @MainActor (PendingChange.ID) async -> Bool = { _ in false }

    /// The sets a version has now, read again each time.
    var versionSets: @MainActor (StoreApp.ID, _ versionID: String) async throws -> ScreenshotSetMove.Target = { _, _ in
        throw AppStoreConnectError.notFound(detail: nil)
    }

    /// How long a new version's screenshots are waited for (tests:
    /// `.immediate`).
    var versionPacing = QueuedVersionPacing.standard
}
