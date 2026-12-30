//
//  PushRequestRun.swift
//  Atlas
//

import Foundation

/// Consecutive requests of one change that don't wait for each other, so
/// they go a few at once instead of one by one: a price test's prices in
/// every country, a new In-App Event's or a retention message's texts in
/// every language. One country's own requests keep their order.
struct PushRequestRun: Hashable, Sendable {
    /// One country's or language's requests, in order.
    struct Lane: Hashable, Sendable {
        /// The territory or locale; a request that names none has its path.
        var partID: String
        /// Indices into the change's requests.
        var steps: [Int]
    }

    /// What the requests make, and the resource they share.
    private struct Family: Hashable {
        var kind: PushStepParts.Kind
        var key: String
    }

    var kind: PushStepParts.Kind
    var range: Range<Int>
    var lanes: [Lane]
    /// Every lane names its country or language, so the row can list them.
    var namesParts: Bool

    /// What the run's requests share in `PushSlots`.
    var slotKey: String {
        switch kind {
        case .countries: SubscriptionStartingPrices.slotKey
        case .languages: "localizations"
        }
    }

    /// Every run of two or more countries or languages in `requests`.
    static func runs(in requests: [PushRequest]) -> [PushRequestRun] {
        guard requests.count > 1 else { return [] }
        let parts = requests.map(part(of:))
        var runs: [PushRequestRun] = []
        var start = 0
        while start < parts.count {
            guard let family = parts[start]?.family else {
                start += 1
                continue
            }
            let end = parts[start...].firstIndex { $0?.family != family } ?? parts.count
            var lanes: [Lane] = []
            for step in start..<end {
                let partID = parts[step]?.id ?? requests[step].path
                if let lane = lanes.firstIndex(where: { $0.partID == partID }) {
                    lanes[lane].steps.append(step)
                } else {
                    lanes.append(Lane(partID: partID, steps: [step]))
                }
            }
            if lanes.count > 1 {
                runs.append(PushRequestRun(
                    kind: family.kind, range: start..<end, lanes: lanes, namesParts: parts[start..<end].allSatisfy { $0?.id != nil }
                ))
            }
            start = end
        }
        return runs
    }

    private static func part(of request: PushRequest) -> (family: Family, id: String?)? {
        if let removal = ScheduledPriceRemoval(request) {
            return (Family(kind: .countries, key: removal.price.subscriptionID), removal.price.territoryID)
        }
        switch request.path {
        case SubscriptionPriceCreateRequest.path:
            guard SubscriptionStartingPrices(request) == nil, let price = SubscriptionPriceCreateRequest(request) else { return nil }
            return (Family(kind: .countries, key: price.subscriptionID), price.territoryID)
        case "/v1/\(InAppEventWriteDocument.type)" where request.method == .post:
            return (Family(kind: .languages, key: InAppEventWriteDocument.type), locale(of: request))
        case let path where path == RetentionRequests.localizationsPath || path.hasPrefix(RetentionRequests.localizationsPath + "/"):
            return (Family(kind: .languages, key: RetentionRequests.localizationsPath), locale(of: request))
        default:
            return nil
        }
    }

    /// The language a `POST` writes; a `PATCH` or `DELETE` doesn't say.
    private static func locale(of request: PushRequest) -> String? {
        let data = PushPagedRead.body(of: request)?["data"] as? [String: Any]
        return (data?["attributes"] as? [String: Any])?["locale"] as? String
    }
}
