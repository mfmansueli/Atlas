//
//  PrivacyPublishBanner.swift
//  Atlas
//

import SwiftUI

/// The worksheet is done and nobody said it's in App Store Connect: what
/// App Privacy's "1 needs you" is about. Apple has no way to read the
/// published answers, so only the person can tell.
struct PrivacyPublishBanner: View {
    let onOpenChecklist: () -> Void
    let onMarkPublished: () -> Void

    var body: some View {
        PrivacyNotice(isWarning: true) {
            Text("""
            **Publish these answers in App Store Connect.** Atlas can’t see if they’re already there. If they are, mark them \
            as published.
            """, comment: "kind:banner")
                .fixedSize(horizontal: false, vertical: true)
        } actions: {
            Button(String(localized: "Open Checklist"), action: onOpenChecklist)
                .accessibilityIdentifier("appInformation.appPrivacy.openChecklist")
            Button(String(localized: "Mark as Published"), action: onMarkPublished)
                .accessibilityIdentifier("appInformation.appPrivacy.markPublishedBanner")
        }
        .accessibilityIdentifier("appInformation.appPrivacy.toPublish")
    }
}
