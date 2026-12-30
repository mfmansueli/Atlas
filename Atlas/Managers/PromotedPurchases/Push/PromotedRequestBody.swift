//
//  PromotedRequestBody.swift
//  Atlas
//

import Foundation

/// The JSON:API documents promoted purchases are written with, and reading
/// them back out of a queued request.
enum PromotedRequestBody {
    static func request(_ method: PushRequest.Method, _ path: String, _ body: [String: Any]) -> PushRequest {
        let data = (try? JSONSerialization.data(withJSONObject: body, options: [.sortedKeys, .withoutEscapingSlashes])) ?? Data()
        return PushRequest(method: method, path: path, body: data)
    }

    static func object(_ request: PushRequest) -> [String: Any]? {
        request.body.flatMap(RetentionJSON.object)
    }

    /// `{"data": {"type": …, "id": …}}`.
    static func reference(_ type: String, _ id: String) -> [String: Any] {
        ["data": ["type": type, "id": id]]
    }
}
