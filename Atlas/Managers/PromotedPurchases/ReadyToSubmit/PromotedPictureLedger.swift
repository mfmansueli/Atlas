//
//  PromotedPictureLedger.swift
//  Atlas
//

import Foundation

/// Pictures this Mac uploaded into a version Apple had rejected. App Store
/// Connect may go on calling that version rejected until it's submitted
/// again, so without this the row would say the new picture was rejected.
/// One is forgotten once its version is seen in review or approved: a
/// later rejection is about it.
@MainActor
final class PromotedPictureLedger {
    static let shared: PromotedPictureLedger = {
        #if DEBUG
        if UnitTestHost.isRunning || DebugScene.requestedID != nil { return PromotedPictureLedger(defaults: nil) }
        #endif
        return PromotedPictureLedger(defaults: .standard)
    }()

    static let key = "promotedPictures.replaced"

    private let defaults: UserDefaults?
    private(set) var pictureIDs: Set<String>

    init(defaults: UserDefaults?, pictureIDs: Set<String> = []) {
        self.defaults = defaults
        self.pictureIDs = pictureIDs.union(defaults?.stringArray(forKey: Self.key) ?? [])
    }

    func note(uploaded pictureID: String) {
        guard pictureIDs.insert(pictureID).inserted else { return }
        save()
    }

    /// Forgets the pictures of versions Apple has moved on with.
    func settle(_ versions: some Sequence<PurchaseVersion>) {
        let settled = versions.filter { $0.stage == .inReview || $0.stage == .approved }.flatMap(\.pictures).map(\.id)
        guard !pictureIDs.isDisjoint(with: settled) else { return }
        pictureIDs.subtract(settled)
        save()
    }

    private func save() {
        defaults?.set(pictureIDs.sorted(), forKey: Self.key)
    }
}
