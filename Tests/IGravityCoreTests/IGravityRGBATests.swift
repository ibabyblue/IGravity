//
//  IGravityRGBATests.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import XCTest
@testable import IGravityCore

final class IGravityRGBATests: XCTestCase {
    func test_init_defaultAlphaIsOne() {
        let c = IGravityRGBA(r: 0.1, g: 0.2, b: 0.3)
        XCTAssertEqual(c.a, 1, accuracy: 1e-9)
    }

    func test_clear_isTransparent() {
        XCTAssertEqual(IGravityRGBA.clear.a, 0, accuracy: 1e-9)
    }
}
