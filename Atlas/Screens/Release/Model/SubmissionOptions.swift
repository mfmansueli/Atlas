//
//  SubmissionOptions.swift
//  Atlas
//

import Foundation

/// What the person chose in the Submit sheet for the version.
struct SubmissionOptions: Hashable, Sendable {
    var buildID: ReleaseBuild.ID?
    var timing = ReleaseTiming.Kind.manual
    /// For "Release on a date".
    var releaseDate = Date.now
    /// "A few people at a time": an app's first version can't, and nothing
    /// is sent for it then.
    var isPhased = true
    var encryption: EncryptionAnswer?

    /// App Store Connect takes a release time on the hour.
    static func onTheHour(_ date: Date) -> Date {
        Date(timeIntervalSince1970: (date.timeIntervalSince1970 / 3600).rounded(.down) * 3600)
    }

    var releaseTiming: ReleaseTiming {
        switch timing {
        case .afterApproval: .afterApproval
        case .manual: .manual
        case .scheduled: .scheduled(Self.onTheHour(releaseDate))
        }
    }

    /// "You release 1.4 yourself, a few people at a time", under "When
    /// Apple approves it".
    func releaseText(version: String, isFirstVersion: Bool) -> String {
        let isPhased = isPhased && !isFirstVersion
        switch timing {
        case .afterApproval:
            return isPhased
                ? String(localized: "People get \(version) right away, a few at a time", comment: "kind:description · Submit sheet, how the version is released")
                : String(localized: "People get \(version) right away", comment: "kind:description · Submit sheet, how the version is released")
        case .manual:
            return isPhased
                ? String(localized: "You release \(version) yourself, a few people at a time", comment: "kind:description · Submit sheet, how the version is released")
                : String(localized: "You release \(version) yourself", comment: "kind:description · Submit sheet, how the version is released")
        case .scheduled:
            let day = Self.onTheHour(releaseDate).formatted(.dateTime.month(.abbreviated).day().hour().minute())
            return isPhased
                ? String(localized: "Not before \(day), a few people at a time", comment: "kind:description · Submit sheet, how the version is released, Nov 24, 9:00")
                : String(localized: "Not before \(day)", comment: "kind:description · Submit sheet, how the version is released, Nov 24, 9:00")
        }
    }
}
