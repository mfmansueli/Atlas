//
//  PeriodDownload.swift
//  Atlas
//

import Foundation

/// What one look for weekly and monthly files found.
struct PeriodDownload: Hashable, Sendable {
    var batches: [PeriodBatch] = []
    /// Why some files weren't read; the ones that were are kept, and these
    /// are asked for at the next check.
    var failure: AppleErrorCopy?
    /// Files listed and left for the next check: too many for one.
    var remaining = 0
}
