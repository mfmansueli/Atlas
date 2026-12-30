//
//  PromotedAppSupportScanner.swift
//  Atlas
//

import Foundation

/// Looks through an app's project for the code that takes a purchase made
/// on the App Store: StoreKit's `PurchaseIntent`, the payment queue's
/// `shouldAddStorePayment`, or a purchase library's name for either. It
/// skips what isn't the app's own code, tests and comments.
enum PromotedAppSupportScanner {
    /// Swift, Objective-C and the cross-platform frameworks' languages.
    static let sourceExtensions: Set<String> = ["swift", "m", "mm", "ts", "tsx", "js", "jsx", "dart"]

    /// What to find, and what to call it.
    private static let signs: [(name: String, expression: String)] = [
        ("PurchaseIntent", #"\bPurchaseIntent\b"#),
        ("shouldAddStorePayment", "shouldAddStorePayment"),
        // RevenueCat, react-native-iap, expo-iap.
        ("readyForPromotedProduct", "readyForPromotedProduct"),
        ("shouldPurchasePromoProduct", "(?i)shouldPurchasePromoProduct"),
        ("promotedProduct", "(?i)(?:get|on)?promotedProduct(?:Listener)?(?:IOS)?\\b"),
    ]

    /// What `folder` shows. Nil when it can't be opened.
    static func scan(folder: URL, now: Date = .now, fileManager: FileManager = .default) -> PromotedAppSupport.Scan? {
        let root = folder.standardizedFileURL.resolvingSymlinksInPath()
        var isDirectory: ObjCBool = false
        guard fileManager.fileExists(atPath: root.path(percentEncoded: false), isDirectory: &isDirectory), isDirectory.boolValue,
              let enumerator = fileManager.enumerator(
                  at: root, includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey], options: [.skipsHiddenFiles]
              )
        else { return nil }
        var read = 0
        while let url = enumerator.nextObject() as? URL {
            let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey])
            if values?.isDirectory == true {
                if isSkipped(url) { enumerator.skipDescendants() }
                continue
            }
            guard sourceExtensions.contains(url.pathExtension.lowercased()), (values?.fileSize ?? 0) <= ReviewRiskProjectReader.fileSizeLimit else { continue }
            read += 1
            guard read <= ReviewRiskProjectReader.swiftFileLimit else { break }
            guard let text = try? String(contentsOf: url, encoding: .utf8) else { continue }
            let path = ReviewRiskProjectReader.relativePath(url, root: root.path(percentEncoded: false))
            if let evidence = evidence(in: text, file: path) { return PromotedAppSupport.Scan(evidence: evidence, readAt: now) }
        }
        return PromotedAppSupport.Scan(evidence: nil, readAt: now)
    }

    /// The first line of `text` that takes a purchase from the App Store.
    static func evidence(in text: String, file: String) -> PromotedAppSupport.Evidence? {
        guard signs.contains(where: { text.range(of: $0.expression, options: .regularExpression) != nil }) else { return nil }
        for (index, line) in ReviewRiskSourceScanner.codeLines(text).enumerated() where !line.isEmpty {
            if let sign = signs.first(where: { line.range(of: $0.expression, options: .regularExpression) != nil }) {
                return PromotedAppSupport.Evidence(what: sign.name, file: file, line: index + 1)
            }
        }
        return nil
    }

    private static func isSkipped(_ url: URL) -> Bool {
        let name = url.lastPathComponent
        return ReviewRiskProjectReader.skippedFolders.contains(name) || ReviewRiskProjectReader.isTestFolder(name)
            || ReviewRiskProjectReader.skippedExtensions.contains(url.pathExtension)
    }
}
