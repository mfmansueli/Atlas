//
//  AppInformationViewModel+Review.swift
//  Atlas
//

import Foundation

// App Review: contact, sign-in and notes for the shown version. The
// password goes to the Keychain as you type; changes only carry a
// placeholder for it.
extension AppInformationViewModel {
    /// App Store Connect's review details with the queued ones on top.
    var review: AppReviewValues? {
        guard let content else { return nil }
        let builder = builder
        return builder.review(content.review, with: changes) { [services] name in
            try? services.secrets.secret(named: name)
        }
    }

    /// The details can change at any time: while Apple has the version, and
    /// once it's on the App Store too.
    var isReviewEditable: Bool { content?.canEditReview ?? false }

    func setReviewText(_ text: String, for field: AppReviewField) {
        guard var values = review, values.text(field) != text else { return }
        values.setText(text, for: field)
        if field == .password { try? services.secrets.setSecret(text.isEmpty ? nil : text, named: builder.passwordSecretName) }
        queueReview(values, field: field)
    }

    func setSignInRequired(_ required: Bool) {
        guard var values = review, values.signInRequired != required else { return }
        values.signInRequired = required
        queueReview(values, field: .signInRequired)
    }

    /// One change per field, or one `POST` when the version has no review
    /// details yet.
    private func queueReview(_ values: AppReviewValues, field: AppReviewField) {
        guard let content, content.canEditReview else { return }
        if content.ids.reviewDetailID == nil {
            apply(builder.newReviewDetailChange(values), id: builder.newReviewDetailChangeID)
        } else {
            apply(builder.reviewFieldChange(field, from: content.review, to: values), id: builder.reviewChangeID(field))
        }
    }

    /// Once the next version is started, the details still queued for the
    /// one on the App Store go with it: App Review reads that one next.
    func carryReviewIntoDraft() {
        guard let content, content.ids.reviewVersion == nil, let next = localNextVersion, let live = loaded?.version, live.state.isLive else { return }
        var ids = content.ids
        ids.reviewVersion = live
        ids.reviewDetailID = loaded?.ids.reviewDetailID
        let old = AppInformationChangeBuilder(appID: app.id, ids: ids)
        carryReviewerFiles(from: old, into: next)
        let fields = AppReviewField.allCases.compactMap { field in queue.change(id: old.reviewChangeID(field)).map { (field, $0) } }
        guard !fields.isEmpty else { return }
        if let password = try? services.secrets.secret(named: old.passwordSecretName) {
            try? services.secrets.setSecret(password, named: builder.passwordSecretName)
        }
        let values = old.review(content.review, with: fields.map(\.1)) { [services] name in try? services.secrets.secret(named: name) }
        for (field, change) in fields {
            queue.discard(id: change.id)
            let id = builder.reviewChangeID(field)
            // What was written for the next version since stays.
            guard queue.change(id: id) == nil, var moved = builder.reviewFieldChange(field, from: content.review, to: values, source: change.source) else {
                continue
            }
            moved.createdAt = change.createdAt
            queue.upsert(next.tie(moved))
        }
    }
}
