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
    private func makeImage(red: CGFloat = 1, green: CGFloat = 0, blue: CGFloat = 0) -> CGImage {
        let cs = CGColorSpaceCreateDeviceRGB()
        let ctx = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8,
                            bytesPerRow: 4, space: cs,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(CGColor(red: red, green: green, blue: blue, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
        return ctx.makeImage()!
    }

    private func ball(_ id: Int,
                      diameter: CGFloat = 40,
                      cgImage: CGImage? = nil,
                      onSelect: @escaping () -> Void = {}) -> IGravityBall {
        IGravityBall(token: AnyHashable(id), cgImage: cgImage ?? makeImage(), diameter: diameter, onSelect: onSelect)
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

    func test_applyBalls_refreshesKeptBallContentWithoutReplacingNode() {
        let scene = makeScene()
        scene.applyBalls([ball(1, diameter: 40, cgImage: makeImage(red: 1, green: 0, blue: 0))])
        let kept = scene.ballNode(for: AnyHashable(1))!
        kept.position = CGPoint(x: 120, y: 140)

        scene.applyBalls([ball(1, diameter: 80, cgImage: makeImage(red: 0, green: 1, blue: 0))])

        let updated = scene.ballNode(for: AnyHashable(1))!
        XCTAssertTrue(updated === kept)
        XCTAssertEqual(updated.diameter, 80, accuracy: 1e-6)
        XCTAssertEqual(updated.position, CGPoint(x: 120, y: 140))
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

    func test_update_skipsPhysicsOnLargeFrameGap() {
        let scene = makeScene()
        scene.update(1.0)                       // 建立基准时间
        scene.update(1.016)                     // 正常帧
        XCTAssertEqual(scene.physicsWorld.speed, 1, accuracy: 1e-6, "正常帧应保持物理积分")
        scene.update(5.0)                       // 大间隔（模拟恢复首帧）→ 本帧跳过物理
        XCTAssertEqual(scene.physicsWorld.speed, 0, accuracy: 1e-6, "异常大 dt 帧应跳过物理积分")
        scene.update(5.016)                     // 恢复正常 → 重新积分
        XCTAssertEqual(scene.physicsWorld.speed, 1, accuracy: 1e-6, "随后正常帧应恢复物理积分")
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

    func test_dropInEnabled_spawnsBallInsideNearTop() {
        let scene = makeScene()   // 默认 dropInEnabled = true
        scene.applyBalls([ball(1, diameter: 40)])
        let node = scene.ballNode(for: AnyHashable(1))!
        // 关键不变量：球必须落在闭合容器内部，否则会停在视口上方不可见（空白页 bug）。
        XCTAssertLessThanOrEqual(node.position.y, scene.size.height,
                                 "入场球必须在容器内（y ≤ height），不能生成在闭合顶壁之外")
        XCTAssertGreaterThanOrEqual(node.position.y, 0, "入场球必须在容器内（y ≥ 0）")
        // 且靠近顶部，以呈现自上而下的下落堆叠效果。
        XCTAssertGreaterThan(node.position.y, scene.size.height / 2,
                             "入场球应靠近顶部（y > height/2）")
    }
}
