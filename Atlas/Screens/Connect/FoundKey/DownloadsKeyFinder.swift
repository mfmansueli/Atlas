//
//  DownloadsKeyFinder.swift
//  Atlas
//

import Darwin
import Foundation

/// Looks for the App Store Connect key the person just downloaded (board
/// 102): only `AuthKey_*.p8` and `ApiKey_*.p8` files, only in
/// `~/Downloads`, newest first, and only one that reads as a P-256 private key. Nothing else in the
/// folder is opened, and nothing is kept: the key goes to the Keychain
/// only when Connect saves it.
///
/// Atlas is sandboxed. Reading Downloads without a file panel needs the
/// Downloads read-only entitlement (`ENABLE_FILE_ACCESS_DOWNLOADS_FOLDER =
/// readonly`, `com.apple.security.files.downloads.read-only`); without it,
/// or when macOS refuses, the folder can't be listed, `find()` returns nil
/// and Connect shows its usual form, where Choose File… and dropping the
/// file work as before.
struct DownloadsKeyFinder: Sendable {
    /// The folder to look in.
    var directory: URL

    /// The person's own Downloads, not the sandbox container's.
    static var live: DownloadsKeyFinder {
        DownloadsKeyFinder(directory: userDownloads)
    }

    /// Where a real launch looks; nil in DEBUG scenes and the unit tests'
    /// host, which never read the person's Downloads.
    static var forThisLaunch: DownloadsKeyFinder? {
        #if DEBUG
        if DebugScene.requestedID != nil || UnitTestHost.isRunning { return nil }
        #endif
        return .live
    }

    /// `~/Downloads` of the person's real home: in the sandbox
    /// `FileManager`'s home is the container's.
    static var userDownloads: URL {
        if let entry = getpwuid(getuid()), let home = entry.pointee.pw_dir {
            return URL(filePath: String(cString: home), directoryHint: .isDirectory).appending(path: "Downloads", directoryHint: .isDirectory)
        }
        return FileManager.default.homeDirectoryForCurrentUser.appending(path: "Downloads", directoryHint: .isDirectory)
    }

    /// Files bigger than this aren't keys (a `.p8` is about 250 bytes).
    static let largestKeySize = 16 * 1024

    /// The newest key file, `.missing` when there's none, nil when the
    /// folder can't be read.
    func find() -> DownloadsKeyLookup? {
        let properties: [URLResourceKey] = [.addedToDirectoryDateKey, .creationDateKey, .fileSizeKey, .isRegularFileKey]
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: properties, options: [.skipsHiddenFiles, .skipsSubdirectoryDescendants]
        ) else { return nil }
        let candidates = urls
            .filter { Self.isKeyFileName($0.lastPathComponent) }
            .map { (url: $0, date: Self.downloadDate(of: $0)) }
            .sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }
        for candidate in candidates {
            if let file = Self.read(candidate.url, downloadedAt: candidate.date) { return .found(file) }
        }
        return .missing
    }

    /// `AuthKey_….p8`, as App Store Connect names the downloads (a
    /// browser's “ (1)” suffix included).
    static func isKeyFileName(_ name: String) -> Bool {
        KeyFileName.prefixes.contains(where: name.hasPrefix) && (name as NSString).pathExtension.lowercased() == "p8"
    }

    /// When the file arrived in the folder, else when it was made.
    private static func downloadDate(of url: URL) -> Date? {
        let values = try? url.resourceValues(forKeys: [.addedToDirectoryDateKey, .creationDateKey])
        return values?.addedToDirectoryDate ?? values?.creationDate
    }

    /// The key in `url`, when it's a small regular file that reads as one.
    private static func read(_ url: URL, downloadedAt: Date?) -> FoundKeyFile? {
        let values = try? url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
        guard values?.isRegularFile == true, (values?.fileSize ?? .max) <= largestKeySize,
              let pem = try? String(contentsOf: url, encoding: .utf8),
              CredentialsValidator.privateKeyIssue(pem) == nil
        else { return nil }
        return FoundKeyFile(key: ImportedPrivateKey(fileName: url.lastPathComponent, pem: pem), downloadedAt: downloadedAt)
    }
}
