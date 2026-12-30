//
//  SampleLedger+Retention.swift
//  Atlas
//

import Foundation

/// The retention messages and offers pushed in the sample.
extension SampleLedger {
    func applying(to content: RetentionContent, appID: StoreApp.ID) -> RetentionContent {
        var content = content
        for change in record.pushed where change.appID == appID {
            if let offer = RetentionQueuedChanges.offer(from: change) {
                var offer = offer
                offer.isQueued = false
                content.offers.removeAll { $0.id == offer.id }
                content.offers.append(offer)
            }
            guard let id = RetentionChangeBuilder.messageID(of: change) else { continue }
            let kept = content.messages.first { $0.id == id }
            guard var message = RetentionQueuedChanges.message(from: change, remote: kept) else { continue }
            message.remote = Self.remote(of: message)
            content.messages.removeAll { $0.id == id }
            content.messages.append(message)
        }
        return content
    }

    /// The message as App Store Connect would have it after the push.
    private static func remote(of message: RetentionMessage) -> RetentionRemoteMessage {
        RetentionRemoteMessage(
            messageID: message.id, referenceName: message.referenceName, subscriptionIDs: message.subscriptionIDs,
            versionID: "sample-version-\(message.id)", versionState: .prepareForSubmission,
            hasLiveVersion: message.remote?.status == .live || message.remote?.hasLiveVersion == true,
            localizations: message.texts.reduce(into: [:]) { all, text in
                all[text.key] = RetentionRemoteLocalization(
                    id: "sample-\(message.id)-\(text.key)", locale: text.key, header: text.value.header, body: text.value.body
                )
            },
            placementID: nil, imageID: message.kind == .image ? message.image?.assetID ?? message.image?.localPath : nil
        )
    }
}
