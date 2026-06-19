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

    /// 按 token 增量更新：新增掉落、删除移除、保留仅刷新回调。
    public func applyBalls(_ balls: [IGravityBall]) {
        let incoming = balls.map { $0.token }
        let diff = diffTokens(current: Array(nodesByToken.keys), incoming: incoming)
        let ballByToken = Dictionary(balls.map { ($0.token, $0) }, uniquingKeysWith: { first, _ in first })

        for token in diff.removed {
            nodesByToken[token]?.removeFromParent()
            nodesByToken[token] = nil
        }
        for token in diff.kept {
            if let ball = ballByToken[token] { nodesByToken[token]?.onSelect = ball.onSelect }
        }
        let newBalls = diff.added.compactMap { ballByToken[$0] }
        addBalls(newBalls)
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

    /// 出生点。`fromTop == true` 时球从顶部上方掉落（入场动画）；
    /// `fromTop == false` 时球直接放置在边界内的随机静止位置。
    private func spawnPosition(diameter: CGFloat, fromTop: Bool) -> CGPoint {
        let x = CGFloat.random(in: diameter...max(diameter, size.width - diameter))
        if fromTop {
            let stagger = CGFloat.random(in: 0...(configuration.dropStaggerWindow * 200))
            return CGPoint(x: x, y: size.height + diameter + stagger)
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
            node.position = spawnPosition(diameter: node.size.width, fromTop: true)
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
