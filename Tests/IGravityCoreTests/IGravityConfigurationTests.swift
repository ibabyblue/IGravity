//
//  IGravityConfigurationTests.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import XCTest
import CoreGraphics
@testable import IGravityCore

final class IGravityConfigurationTests: XCTestCase {
    func test_defaults() {
        let c = IGravityConfiguration()
        XCTAssertEqual(c.gravityStrength, 9.8, accuracy: 1e-9)
        XCTAssertEqual(c.restitution, 0.3, accuracy: 1e-9)
        XCTAssertEqual(c.friction, 0.4, accuracy: 1e-9)
        XCTAssertEqual(c.linearDamping, 0.1, accuracy: 1e-9)
        XCTAssertEqual(c.dropStaggerWindow, 0.4, accuracy: 1e-9)
        XCTAssertTrue(c.dropInEnabled)
        XCTAssertTrue(c.motionEnabled)
        XCTAssertTrue(c.wallsEnabled)
        XCTAssertEqual(c.sceneBackground, .clear)
    }
}
