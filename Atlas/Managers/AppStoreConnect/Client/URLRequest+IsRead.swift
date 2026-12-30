//
//  URLRequest+IsRead.swift
//  Atlas
//

import Foundation

extension URLRequest {
    /// A `GET`: it changes nothing, so asking again is safe.
    var isRead: Bool { (httpMethod ?? "GET") == "GET" }
}
