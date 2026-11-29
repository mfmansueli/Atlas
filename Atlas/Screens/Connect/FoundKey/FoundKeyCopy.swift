//
//  FoundKeyCopy.swift
//  Atlas
//

import Foundation

/// Board 102's words for the key Atlas found in Downloads, with their
/// kinds (README-DS §9).
enum FoundKeyCopy {
    static func foundTitle(_ fileName: String) -> String {
        String(localized: "Found \(fileName) in Downloads", comment: "kind:title")
    }

    /// “Key ID ABC123 · downloaded today at 10:12”; either half alone when
    /// the other isn't known.
    static func foundHint(keyID: String?, downloadedAt: Date?, now: Date = .now, calendar: Calendar = .current) -> String? {
        let downloaded = downloadedAt.map { downloadedText($0, now: now, calendar: calendar) }
        switch (keyID, downloaded) {
        case let (keyID?, downloaded?): return String(localized: "Key ID \(keyID) · \(downloaded)", comment: "kind:hint")
        case let (keyID?, nil): return String(localized: "Key ID \(keyID)", comment: "kind:hint")
        case let (nil, downloaded?): return downloaded
        case (nil, nil): return nil
        }
    }

    /// “downloaded today at 10:12”, “downloaded yesterday at 18:40”, or
    /// “downloaded Nov 24 at 09:05”.
    static func downloadedText(_ date: Date, now: Date = .now, calendar: Calendar = .current) -> String {
        let time = date.formatted(date: .omitted, time: .shortened)
        if calendar.isDate(date, inSameDayAs: now) {
            return String(localized: "downloaded today at \(time)", comment: "kind:hint")
        }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) {
            return String(localized: "downloaded yesterday at \(time)", comment: "kind:hint")
        }
        let day = date.formatted(.dateTime.month(.abbreviated).day())
        return String(localized: "downloaded \(day) at \(time)", comment: "kind:hint")
    }

    /// “AuthKey_ABC123.p8 · Key ID ABC123”, the file once it's in use.
    static func usedTitle(fileName: String, keyID: String?) -> String {
        guard let keyID, !keyID.isEmpty else { return fileName }
        return String(localized: "\(fileName) · Key ID \(keyID)", comment: "kind:title")
    }

    static let usedHint = String(localized: "Copied into Atlas’s keychain. You can delete the download.", comment: "kind:hint")
    static let checkingTitle = String(localized: "Checking the key with Apple…", comment: "kind:loading")
    static let checkingHint = String(localized: "Reading which apps it can see", comment: "kind:loading")
    static let fromDownloads = String(localized: "From Downloads", comment: "kind:hint")
    static let missingTitle = String(localized: "No key file in Downloads", comment: "kind:title")
    static let missingHint = String(localized: "Make one in Users and Access → Integrations, then come back.", comment: "kind:hint")
    static let useIt = String(localized: "Use It", comment: "kind:button")
    static let chooseAnother = String(localized: "Choose Another…", comment: "kind:button")
    static let change = String(localized: "Change", comment: "kind:button")
    static let chooseFile = String(localized: "Choose File…", comment: "kind:button")
    static let openAppStoreConnect = String(localized: "Open App Store Connect", comment: "kind:button")
    /// 403 (board 102, `h-err`): the error's two sentences.
    static let roleTitle = String(localized: "This key can’t read apps.", comment: "kind:error")
    static let roleMessage = String(localized: "Make a Team Key with Admin or App Manager access.", comment: "kind:error")
    static let roleDetails = String(localized: "App Store Connect answered 403 (FORBIDDEN_ERROR).", comment: "kind:error")
}
