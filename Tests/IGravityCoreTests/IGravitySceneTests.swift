//
//  IGravitySceneTests.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import XCTest
import SpriteKit
@testable import IGravityCore

@MainActor
final class IGravitySceneTests: XCTestCase {

    /// 生成一张纯色 1x1 CGImage 供测试构造球。
    private func makeImage() -> CGImage {
        let cs = CGColorSpaceCreateDeviceRGB()
        let ctx = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8,
                            bytesPerRow: 4, space: cs,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
        return ctx.makeImage()!
    }

    private func ball(_ id: Int, diameter: CGFloat = 40, onSelect: @escaping () -> Void = {}) -> IGravityBall {
        IGravityBall(token: AnyHashable(id), cgImage: makeImage(), diameter: diameter, onSelect: onSelect)
    }

    private func makeScene() -> IGravityScene {
        let scene = IGravityScene(configuration: IGravityConfiguration(), motionSource: FakeMotionSource())
        scene.size = CGSize(width: 300, height: 300)
        return scene
    }

    func test_applyBalls_setsCount() {
        let scene = makeScene()
        scene.applyBalls([ball(1), ball(2), ball(3)])
        XCTAssertEqual(scene.ballCount, 3)
    }

    func test_applyBalls_incremental_addRemoveKeep() {
        let scene = makeScene()
        scene.applyBalls([ball(1), ball(2), ball(3)])
        let kept = scene.ballNode(for: AnyHashable(2))
        scene.applyBalls([ball(2), ball(3), ball(4)])
        XCTAssertEqual(scene.ballCount, 3)
        XCTAssertNil(scene.ballNode(for: AnyHashable(1)))           // removed
        XCTAssertNotNil(scene.ballNode(for: AnyHashable(4)))        // added
        XCTAssertTrue(scene.ballNode(for: AnyHashable(2)) === kept) // kept same node
    }

    func test_configuration_pluggedIntoBallPhysics() {
        let scene = makeScene()
        scene.applyBalls([ball(1, diameter: 50)])
        let body = scene.ballNode(for: AnyHashable(1))?.physicsBody
        let config = IGravityConfiguration()
        XCTAssertEqual(body?.restitution ?? -1, config.restitution, accuracy: 1e-6)
        XCTAssertEqual(body?.friction ?? -1, config.friction, accuracy: 1e-6)
        XCTAssertEqual(body?.linearDamping ?? -1, config.linearDamping, accuracy: 1e-6)
    }

    func test_walls_builtForValidSize() {
        let scene = makeScene()
        XCTAssertNotNil(scene.physicsBody)   // size 已设置 → 四壁存在
    }

    func test_handleTap_firesOnSelectOfHitBall() {
        let scene = makeScene()
        var firedToken: Int?
        scene.applyBalls([ball(7, diameter: 40, onSelect: { firedToken = 7 })])
        let node = scene.ballNode(for: AnyHashable(7))!
        node.position = CGPoint(x: 150, y: 150)   // 固定位置以便命中
        scene.handleTap(atScenePoint: CGPoint(x: 150, y: 150))
        XCTAssertEqual(firedToken, 7)
    }

    func test_handleTap_missDoesNothing() {
        let scene = makeScene()
        var fired = false
        scene.applyBalls([ball(7, onSelect: { fired = true })])
        scene.ballNode(for: AnyHashable(7))!.position = CGPoint(x: 10, y: 10)
        scene.handleTap(atScenePoint: CGPoint(x: 280, y: 280))
        XCTAssertFalse(fired)
    }

    func test_dropInDisabled_spawnsBallInsideBounds() {
        var config = IGravityConfiguration()
        config.dropInEnabled = false
        let scene = IGravityScene(configuration: config, motionSource: FakeMotionSource())
        scene.size = CGSize(width: 300, height: 300)
        scene.applyBalls([ball(1, diameter: 40)])
        let node = scene.ballNode(for: AnyHashable(1))!
        XCTAssertLessThanOrEqual(node.position.y, scene.size.height,
                                 "dropInEnabled=false 应将球置于视图内（y ≤ height）")
        XCTAssertGreaterThanOrEqual(node.position.y, 0,
                                    "dropInEnabled=false 应将球置于视图内（y ≥ 0）")
    }

    func test_dropInEnabled_spawnsBallAboveTop() {
        let scene = makeScene()   // 默认 dropInEnabled = true
        scene.applyBalls([ball(1, diameter: 40)])
        let node = scene.ballNode(for: AnyHashable(1))!
        XCTAssertGreaterThan(node.position.y, scene.size.height,
                             "dropInEnabled=true 应将球置于顶部上方（y > height）")
    }
}
