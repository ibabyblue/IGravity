//
//  GravityMappingTests.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import XCTest
import CoreGraphics
@testable import IGravityCore

final class GravityMappingTests: XCTestCase {
    func test_upright_pointsDown() {
        let v = GravityMapping.sceneGravity(deviceGX: 0, deviceGY: -1, strength: 9.8)
        XCTAssertEqual(v.dx, 0, accuracy: 1e-9)
        XCTAssertEqual(v.dy, -9.8, accuracy: 1e-9)
    }

    func test_tiltRight_pointsRight() {
        let v = GravityMapping.sceneGravity(deviceGX: 1, deviceGY: 0, strength: 9.8)
        XCTAssertEqual(v.dx, 9.8, accuracy: 1e-9)
        XCTAssertEqual(v.dy, 0, accuracy: 1e-9)
    }
}

/// 注入用的假 source：手动触发 handler，验证 driver 经 mapping 抛出正确向量。
final class FakeMotionSource: MotionSource {
    var isAvailable = true
    private var handler: ((Double, Double) -> Void)?
    func start(_ handler: @escaping (Double, Double) -> Void) { self.handler = handler }
    func stop() { handler = nil }
    func emit(gx: Double, gy: Double) { handler?(gx, gy) }
}

final class MotionGravityDriverTests: XCTestCase {
    func test_driver_mapsAndForwards() {
        let fake = FakeMotionSource()
        let driver = MotionGravityDriver(source: fake, strength: 10)
        var got: CGVector?
        driver.onGravity = { got = $0 }
        driver.start()
        fake.emit(gx: 0, gy: -1)
        XCTAssertEqual(got?.dx ?? .nan, 0, accuracy: 1e-9)
        XCTAssertEqual(got?.dy ?? .nan, -10, accuracy: 1e-9)
    }

    func test_isAvailable_reflectsSource() {
        let fake = FakeMotionSource(); fake.isAvailable = false
        let driver = MotionGravityDriver(source: fake, strength: 1)
        XCTAssertFalse(driver.isAvailable)
    }
}
