//
//  IGravityScene.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import SpriteKit

/// 重力物理世界：四壁围合、球互相碰撞、默认向下重力或随设备倾斜，入场错峰掉落，点击命中回调。
public final class IGravityScene: SKScene {

    private let configuration: IGravityConfiguration
    private let motionDriver: MotionGravityDriver
    private var nodesByToken: [AnyHashable: IGravityBallNode] = [:]

    public init(configuration: IGravityConfiguration, motionSource: MotionSource = CoreMotionSource()) {
        self.configuration = configuration
        self.motionDriver = MotionGravityDriver(source: motionSource, strength: configuration.gravityStrength)
        super.init(size: .zero)
        scaleMode = .resizeFill
        backgroundColor = SKColor(red: CGFloat(configuration.sceneBackground.r),
                                  green: CGFloat(configuration.sceneBackground.g),
                                  blue: CGFloat(configuration.sceneBackground.b),
                                  alpha: CGFloat(configuration.sceneBackground.a))
        physicsWorld.gravity = CGVector(dx: 0, dy: -configuration.gravityStrength)
        motionDriver.onGravity = { [weak self] v in self?.physicsWorld.gravity = v }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// 单帧最大时间步。超过它（典型为从 inactive/后台恢复后的首帧，dt≈整段暂停时长）就跳过该帧物理积分，
    /// 防止一步巨大 dt 把下落中的球瞬移到底部 / 积分到深穿透。正常帧(16ms)与卡顿帧(25ms)都远小于它，不会误伤。
    private let maxFrameDelta: TimeInterval = 0.1
    private var lastUpdateTime: TimeInterval = 0

    public override func update(_ currentTime: TimeInterval) {
        super.update(currentTime)
        defer { lastUpdateTime = currentTime }
        guard lastUpdateTime > 0 else { return }
        let dt = currentTime - lastUpdateTime
        if dt > maxFrameDelta {
            physicsWorld.speed = 0          // 异常帧：本帧不积分
        } else if physicsWorld.speed == 0 {
            physicsWorld.speed = 1          // 恢复正常积分
        }
    }

    // MARK: 边界

    public override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        rebuildWalls()
    }

    private func rebuildWalls() {
        guard configuration.wallsEnabled, size.width > 0, size.height > 0 else {
            physicsBody = nil
            return
        }
        let body = SKPhysicsBody(edgeLoopFrom: CGRect(origin: .zero, size: size))
        body.restitution = configuration.restitution
        body.friction = configuration.friction
        physicsBody = body
    }

    // MARK: 增量应用

    public var ballCount: Int { nodesByToken.count }
    public func ballNode(for token: AnyHashable) -> IGravityBallNode? { nodesByToken[token] }

    /// 按 token 增量更新：新增掉落、删除移除、保留节点默认刷新内容与回调。
    public func applyBalls(_ balls: [IGravityBall], refreshKeptContent: Bool = true) {
        let incoming = balls.map { $0.token }
        let diff = diffTokens(current: Array(nodesByToken.keys), incoming: incoming)
        let ballByToken = Dictionary(balls.map { ($0.token, $0) }, uniquingKeysWith: { first, _ in first })

        for token in diff.removed {
            nodesByToken[token]?.removeFromParent()
            nodesByToken[token] = nil
        }
        for token in diff.kept {
            if let ball = ballByToken[token], let node = nodesByToken[token] {
                node.onSelect = ball.onSelect
                if refreshKeptContent {
                    node.updateTexture(SKTexture(cgImage: ball.cgImage), diameter: ball.diameter)
                }
            }
        }
        let newBalls = diff.added.compactMap { ballByToken[$0] }
        addBalls(newBalls)
    }

    public func updateBall(token: AnyHashable, cgImage: CGImage, diameter: CGFloat) {
        nodesByToken[token]?.updateTexture(SKTexture(cgImage: cgImage), diameter: diameter)
    }

    private func addBalls(_ balls: [IGravityBall]) {
        for ball in balls {
            let node = IGravityBallNode(token: ball.token,
                                        texture: SKTexture(cgImage: ball.cgImage),
                                        diameter: ball.diameter,
                                        configuration: configuration,
                                        onSelect: ball.onSelect)
            node.position = spawnPosition(diameter: ball.diameter, fromTop: configuration.dropInEnabled)
            addChild(node)
            nodesByToken[ball.token] = node
        }
    }

    /// 出生点（始终在闭合容器内部）。`fromTop == true` 时球生成在靠近顶部的区域，
    /// 随后受重力下落堆叠，呈现入场效果；`fromTop == false` 时球放置在边界内任意随机静止位置。
    ///
    /// 注意：容器四壁是闭合的 `edgeLoop`（含顶壁），球绝不能生成在 `y > size.height` 之外，
    /// 否则会停留在视口上方不可见。
    private func spawnPosition(diameter: CGFloat, fromTop: Bool) -> CGPoint {
        let x = CGFloat.random(in: diameter...max(diameter, size.width - diameter))
        if fromTop {
            // 容器内部靠近顶部：在 [topY - span, topY] 内错峰生成，span 受容器高度约束。
            let topY = max(diameter, size.height - diameter)
            let span = min(configuration.dropStaggerWindow * 200, max(0, topY - diameter))
            let y = topY - CGFloat.random(in: 0...span)
            return CGPoint(x: x, y: y)
        } else {
            let y = CGFloat.random(in: diameter...max(diameter, size.height - diameter))
            return CGPoint(x: x, y: y)
        }
    }

    /// 重播入场：把所有球移回顶部上方重新掉落（始终使用入场路径，忽略 dropInEnabled）。
    public func dropIn() {
        for node in nodesByToken.values {
            node.physicsBody?.velocity = .zero
            node.physicsBody?.angularVelocity = 0
            node.position = spawnPosition(diameter: node.diameter, fromTop: true)
        }
    }

    // MARK: 倾斜重力

    public func setMotionEnabled(_ enabled: Bool) {
        guard enabled, configuration.motionEnabled, motionDriver.isAvailable else {
            motionDriver.stop()
            physicsWorld.gravity = CGVector(dx: 0, dy: -configuration.gravityStrength)
            return
        }
        physicsWorld.gravity = CGVector(dx: 0, dy: -configuration.gravityStrength)
        motionDriver.start()
    }

    // MARK: 命中

    /// 命中最上层球并回调其 onSelect。
    public func handleTap(atScenePoint point: CGPoint) {
        let hit = nodes(at: point)
            .compactMap { $0 as? IGravityBallNode }
            .max(by: { $0.zPosition < $1.zPosition })
        hit?.onSelect()
    }
}
