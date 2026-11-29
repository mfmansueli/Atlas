//
//  AppSectionModels+ReleaseVersion.swift
//  Atlas
//

import Foundation

// The version Review & Push says a push waits on, from the kept release
// model.
extension AppSectionModels {
    /// The app's version that can still change, as the release model last
    /// read it; nil before it read one, or once it's with App Review.
    var releaseVersion: ReviewPushVersion? {
        guard let release, let status = release.status else { return nil }
        return ReviewPushVersion(status, appID: release.app.id)
    }
}
