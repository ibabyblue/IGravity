//
//  DemoCatalogTests.swift
//  IGravityDemoTests
//
//  Created by ibabyblue on 2026/07/18.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import XCTest
@testable import IGravityDemo

@MainActor
final class DemoCatalogTests: XCTestCase {
    func testRootTabsCoverEveryPublicIntegrationMode() throws {
        let root = RootTabController()
        root.loadViewIfNeeded()

        let titles = try XCTUnwrap(root.viewControllers).map { $0.tabBarItem.title ?? "" }
        XCTAssertEqual(titles, ["UIKit", "SwiftUI", "UIKit Images", "SwiftUI Images"])
    }

    func testRemoteImageSamplesAreUniqueHTTPSURLs() {
        let samples = DemoImageItem.samples

        XCTAssertEqual(samples.count, 20)
        XCTAssertEqual(Set(samples.map(\.id)).count, samples.count)
        XCTAssertEqual(Set(samples.map(\.url)).count, samples.count)
        XCTAssertTrue(samples.allSatisfy { $0.url.scheme == "https" && $0.url.host != nil })
    }
}
