//
//  LiveScreenshotsServices+PageTests.swift
//  Atlas
//

import Foundation

extension LiveScreenshotsServices: PageTestProviding {
    var pageTests: any PageTestServices { LivePageTestServices(client: client.askingApple) }
}
