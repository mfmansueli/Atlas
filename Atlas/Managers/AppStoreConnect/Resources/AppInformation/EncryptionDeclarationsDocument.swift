//
//  EncryptionDeclarationsDocument.swift
//  Atlas
//

import Foundation

/// A page of the app's encryption declarations with each one's document in
/// `included`.
struct EncryptionDeclarationsDocument: Decodable, Sendable {
    typealias Declaration = AppInformationResourceDocument<AppEncryptionDeclarationAttributes>.Resource
    typealias Document = AppStoreConnectResource<EncryptionDocumentAttributes>

    var data: [Declaration]
    var included: [Document]?
    var links: AppStoreConnectPageLinks?
}
