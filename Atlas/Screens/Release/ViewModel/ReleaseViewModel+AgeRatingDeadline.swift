//
//  ReleaseViewModel+AgeRatingDeadline.swift
//  Atlas
//

import Foundation

extension ReleaseViewModel {
    /// The age rating answers Apple wants from every app by a day, from
    /// App Information as the window keeps it.
    var ageRatingDeadline: AgeRatingDeadline? {
        _ = appInformationReads
        return appInformationModel()?.ageRatingDeadline(now: now())
    }
}
