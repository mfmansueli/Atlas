//
//  AppleAdsResponder.swift
//  AtlasTests
//

import Foundation

/// Answers `LiveAppleAdsService`'s requests in a test, by path, and keeps
/// them. Nothing leaves the Mac.
final class AppleAdsResponder: @unchecked Sendable {
    struct Answer {
        var status = 200
        var body = "{}"
        var headers: [String: String] = [:]
    }

    private let lock = NSLock()
    private var answers: [String: [Answer]]
    private var requests: [URLRequest] = []

    /// Each path's answers in order; the last one repeats.
    init(_ answers: [String: [Answer]]) {
        self.answers = answers
    }

    static let token = Answer(body: #"{"access_token": "first", "expires_in": 3600}"#)
    static let otherToken = Answer(body: #"{"access_token": "second", "expires_in": 3600}"#)
    static let scores = Answer(body: #"""
    {"result": {"rows": [{"month": "2026-11", "countryOrRegion": "US", "searchTerm": "mood", "searchPopularity1to100": 47}]}}
    """#)

    var asked: [URLRequest] { lock.withLock { requests } }

    func paths() -> [String] { asked.compactMap { $0.url?.lastPathComponent } }

    @Sendable
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        guard let url = request.url else { throw URLError(.badURL) }
        let answer = try lock.withLock { () throws -> Answer in
            requests.append(request)
            guard var left = answers[url.lastPathComponent], let answer = left.first else { throw URLError(.notConnectedToInternet) }
            if left.count > 1 {
                left.removeFirst()
                answers[url.lastPathComponent] = left
            }
            return answer
        }
        guard let response = HTTPURLResponse(url: url, statusCode: answer.status, httpVersion: nil, headerFields: answer.headers) else {
            throw URLError(.badServerResponse)
        }
        return (Data(answer.body.utf8), response)
    }
}
