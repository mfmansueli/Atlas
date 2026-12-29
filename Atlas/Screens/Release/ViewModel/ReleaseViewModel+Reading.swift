//
//  ReleaseViewModel+Reading.swift
//  Atlas
//

import Foundation

extension ReleaseViewModel {
    /// Nothing about the version yet; or its questions, which decide what
    /// Atlas says about it, haven't been read: it never says "ready" first
    /// and takes it back.
    var isReadingFirst: Bool {
        if status == nil { return !hasLoaded }
        guard phase == .prepare, readAppInformation != nil else { return false }
        return appInformationModel() == nil && appInformationReads == 0
    }
}
