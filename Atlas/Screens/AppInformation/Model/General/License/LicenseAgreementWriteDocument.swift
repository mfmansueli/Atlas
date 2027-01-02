//
//  LicenseAgreementWriteDocument.swift
//  Atlas
//

import Foundation

/// The body of a write of the app's own license agreement: `POST
/// /v1/endUserLicenseAgreements` with the app, or `PATCH …/{id}` with what
/// changed. Apple puts the territories sent in place of all it had.
struct LicenseAgreementWriteDocument: Codable, Hashable, Sendable {
    static let type = "endUserLicenseAgreements"
    static let collectionPath = "/v1/endUserLicenseAgreements"

    var data: Resource

    struct Resource: Codable, Hashable, Sendable {
        var type = LicenseAgreementWriteDocument.type
        var id: String?
        var attributes: Attributes?
        var relationships: Relationships?
    }

    struct Attributes: Codable, Hashable, Sendable {
        var agreementText: String?
    }

    struct Relationships: Codable, Hashable, Sendable {
        var app: App?
        var territories: Territories?
    }

    struct App: Codable, Hashable, Sendable {
        var data: Identifier
    }

    struct Territories: Codable, Hashable, Sendable {
        var data: [Identifier]
    }

    struct Identifier: Codable, Hashable, Sendable {
        var type: String
        var id: String
    }

    /// The agreement's text, when this writes it.
    var text: String? { data.attributes?.agreementText }

    /// Its countries, when this writes them.
    var territoryIDs: Set<String>? { data.relationships?.territories.map { Set($0.data.map(\.id)) } }

    static func create(_ agreement: CustomLicenseAgreement, appID: StoreApp.ID) -> PushRequest {
        request(.post, collectionPath, Resource(
            attributes: Attributes(agreementText: agreement.text),
            relationships: Relationships(app: App(data: Identifier(type: "apps", id: appID)), territories: territories(agreement.territoryIDs))
        ))
    }

    /// Only what differs from `old`.
    static func update(_ id: String, from old: CustomLicenseAgreement, to new: CustomLicenseAgreement) -> PushRequest {
        request(.patch, "\(collectionPath)/\(id)", Resource(
            id: id,
            attributes: new.text == old.text ? nil : Attributes(agreementText: new.text),
            relationships: new.territoryIDs == old.territoryIDs ? nil : Relationships(territories: territories(new.territoryIDs))
        ))
    }

    /// The document a queued request carries; nil for any other.
    init?(_ request: PushRequest) {
        guard request.path.hasPrefix(Self.collectionPath), let body = request.body,
              let document = try? JSONDecoder().decode(LicenseAgreementWriteDocument.self, from: body) else { return nil }
        self = document
    }

    private init(data: Resource) {
        self.data = data
    }

    private static func territories(_ ids: Set<String>) -> Territories {
        Territories(data: ids.sorted().map { Identifier(type: "territories", id: $0) })
    }

    /// Sorted, so the same agreement is always the same bytes.
    private static func request(_ method: PushRequest.Method, _ path: String, _ resource: Resource) -> PushRequest {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return PushRequest(method: method, path: path, body: try? encoder.encode(LicenseAgreementWriteDocument(data: resource)))
    }
}
