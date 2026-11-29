//
//  OfferResultChangeKind.swift
//  Atlas
//

import Foundation

/// What a change Results reads did: an introductory offer (created,
/// replaced, ended or deleted), another subscription offer (promotional,
/// win-back, offer code), or prices.
enum OfferResultChangeKind: String, Hashable, Sendable {
    case introductoryOffer
    case otherOffer
    case price

    /// The numbers its rows read, before trials are known: an
    /// introductory offer adds trial → paid and paid per download once
    /// there are trials (`OfferResultsEvaluator`).
    var metrics: [OfferMetric] {
        switch self {
        case .introductoryOffer: [.trialStartsPerDownload, .trialToPaid, .paidPerDownload]
        case .otherOffer, .price: [.paidPerDownload]
        }
    }
}
