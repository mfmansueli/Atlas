//
//  ScreenshotFolderImporter+Watch.swift
//  Atlas
//

import Foundation

// Apple Watch takes one size in every language (board 94): an imported
// folder's watch files of another size than the languages it doesn't
// import use (or, without them, than its first watch file) are skipped,
// saying why.
extension ScreenshotFolderImporter {
    func applyingWatchRule(to rows: [ScreenshotFolderImportRow]) -> [ScreenshotFolderImportRow] {
        let imported = Set(rows.filter { $0.displayType == .watch }.compactMap(\.localeCode))
        // The languages the folder doesn't change, then the ones it brought
        // before this one.
        var others = watchSizes.filter { !imported.contains($0.key) }.values.flatMap(\.self)
        return rows.map { row in
            guard row.displayType == .watch, row.isReady else { return row }
            var inUse = WatchSizeRule.InUse(otherLanguages: others)
            defer { others += inUse.thisLanguage }
            var files: [ScreenshotHandChosenFile] = []
            var skipped = row.skippedFiles
            var firstProblem: String?
            for file in row.files {
                guard let size = file.pixelSize else { continue }
                switch WatchSizeRule.check(size, inUse: inUse) {
                case .fits:
                    files.append(file)
                    inUse.thisLanguage.append(size)
                case let .mismatch(uses, inOthers):
                    skipped.append("\(file.fileName): \(ScreenshotHandFileCheck.otherWatchSize(size, uses: uses, inOtherLanguages: inOthers).shortTitle)")
                    if firstProblem == nil { firstProblem = WatchSizeRule.problem(uses: uses, inOtherLanguages: inOthers) }
                }
            }
            return ScreenshotFolderImportRow(
                folderName: row.folderName, localeCode: row.localeCode, languageName: row.languageName, displayType: row.displayType,
                files: files, skippedFiles: skipped, problem: files.isEmpty ? firstProblem : nil
            )
        }
    }
}
