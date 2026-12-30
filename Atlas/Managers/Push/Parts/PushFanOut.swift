//
//  PushFanOut.swift
//  Atlas
//

import Foundation

/// Sends the same thing to many countries, a few at once (`PushSlots`),
/// where one of them refused shouldn't cost the others theirs.
///
/// The first few go alone: when Apple refuses every one, the request itself
/// is wrong and the rest aren't tried. Otherwise the rest go too, and the
/// refused ones are named at the end (`PushStepPartsRefused`), as they are
/// when a retry finds only them left (`othersHaveIt`). Anything but a
/// refusal (the hourly limit, the key, no network) stops at once.
@MainActor
enum PushFanOut {
    static func send(
        _ countries: [String],
        slots: PushSlots,
        key: String,
        othersHaveIt: Bool = false,
        _ operation: @escaping @Sendable (String) async throws -> AppStoreConnectResponse,
        report: (PushStepPartsEvent) -> Void,
        note: (AppStoreConnectRateLimit?) -> Void
    ) async throws {
        var refused: [(country: String, error: AppStoreConnectError)] = []
        let first = Array(countries.prefix(PushSchedule.concurrentRequests))
        for wave in [first, Array(countries.dropFirst(first.count))] {
            try await slots.forEach(wave, key: key) { country -> Result<AppStoreConnectResponse, AppStoreConnectError> in
                do {
                    return try await .success(operation(country))
                } catch let error as AppStoreConnectError where error.isRefusal {
                    return .failure(error)
                }
            } finished: { country, result in
                switch result {
                case let .success(response):
                    note(response.rateLimit)
                    report(.changed([country], .done))
                case let .failure(error):
                    refused.append((country, error))
                    report(.changed([country], .failed(PushController.refusalText(error))))
                }
            } starting: { country in
                report(.changed([country], .sending))
            } failed: { country, error in
                report(.changed([country], PushProgressState(partError: error)))
            }
            let isOnlyThese = othersHaveIt && countries.count == first.count
            if wave == first, !isOnlyThese, refused.count == first.count, let error = refused.first?.error { throw error }
        }
        guard let error = refused.first?.error else { return }
        throw PushStepPartsRefused(kind: .countries, ids: refused.map(\.country), reason: error.pushFailureText)
    }
}
