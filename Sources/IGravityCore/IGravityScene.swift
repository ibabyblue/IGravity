//
//  IGravityScene.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import SpriteKit

/// A SpriteKit physics scene that contains, moves, and selects gravity-driven balls.
///
/// The scene incrementally reconciles balls by stable token, optionally encloses them with four
/// collision walls, applies downward or device-driven gravity, and supports drop-in replay.
public final class IGravityScene: SKScene {

    /// The immutable physics, motion, boundary, and appearance settings for this scene.
    private let configuration: IGravityConfiguration

    /// The driver that maps motion-source samples into SpriteKit gravity vectors.
    private let motionDriver: MotionGravityDriver

    /// The live ball nodes keyed by their stable identity tokens.
    private var nodesByToken: [AnyHashable: IGravityBallNode] = [:]

    /// Creates an empty gravity scene with an injectable motion source.
    ///
    /// - Parameters:
    ///   - configuration: The settings used for physics, motion, boundaries, and appearance.
    ///   - motionSource: The source of device-gravity samples. The default uses Core Motion.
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
    /// Storyboard and archive construction are unavailable because the scene requires configuration.
    ///
    /// - Parameter coder: The decoder supplied by SpriteKit.
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// The largest frame interval allowed to advance the physics simulation.
    ///
    /// A longer interval commonly represents the first frame after inactivity or backgrounding.
    /// Skipping that interval prevents a single large integration step from moving balls through
    /// the floor or deep into a collision boundary.
    private let maxFrameDelta: TimeInterval = 0.1

    /// The timestamp of the previous scene update, or zero before the first completed frame.
    private var lastUpdateTime: TimeInterval = 0

    /// Advances frame bookkeeping and suppresses abnormally large physics integration steps.
    ///
    /// - Parameter currentTime: The current SpriteKit simulation timestamp.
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

    /// Rebuilds collision walls after the scene's drawable size changes.
    ///
    /// - Parameter oldSize: The scene size before the change.
    public override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        rebuildWalls()
    }

    /// Replaces the scene boundary with a four-sided edge loop for the current size.
    ///
    /// The method removes the boundary when walls are disabled or the scene has no positive area.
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

    /// The number of live ball nodes currently attached to the scene.
    public var ballCount: Int { nodesByToken.count }

    /// Returns the live node for a stable ball token.
    ///
    /// - Parameter token: The identity token of the requested ball.
    /// - Returns: The matching node, or `nil` when the token is not present.
    public func ballNode(for token: AnyHashable) -> IGravityBallNode? { nodesByToken[token] }

    /// Incrementally reconciles the scene's live nodes with a desired ball collection.
    ///
    /// Added balls receive new nodes, removed balls leave the scene, and retained nodes always
    /// receive the latest selection action. By default, retained nodes also refresh their texture
    /// and diameter without losing their identity or position.
    ///
    /// - Parameters:
    ///   - balls: The desired balls in incoming order.
    ///   - refreshKeptContent: Whether retained nodes refresh their texture and diameter.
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

    /// Updates the texture and diameter of one live ball without replacing its node.
    ///
    /// The method has no effect when the token is not present.
    ///
    /// - Parameters:
    ///   - token: The stable identity of the ball to update.
    ///   - cgImage: The new image rendered inside the ball.
    ///   - diameter: The new diameter, in points.
    public func updateBall(token: AnyHashable, cgImage: CGImage, diameter: CGFloat) {
        nodesByToken[token]?.updateTexture(SKTexture(cgImage: cgImage), diameter: diameter)
    }

    /// Creates and attaches nodes for balls that do not already exist in the scene.
    ///
    /// - Parameter balls: The new balls to add.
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

    /// Chooses a random spawn point that remains inside the closed scene bounds.
    ///
    /// Top spawning uses a height-constrained band near the upper boundary so the ball can fall
    /// into the pile without starting above the edge loop. General spawning chooses any valid
    /// vertical point inside the container.
    ///
    /// - Parameters:
    ///   - diameter: The ball diameter used to inset the valid region, in points.
    ///   - fromTop: Whether to constrain the result to the top spawn band.
    /// - Returns: A random scene point inside the ball-safe bounds.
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

    /// Replays the drop-in motion by moving every ball back to the top spawn band.
    ///
    /// This command clears current velocities and always uses the entry path, regardless of the
    /// configuration's `dropInEnabled` value.
    public func dropIn() {
        for node in nodesByToken.values {
            node.physicsBody?.velocity = .zero
            node.physicsBody?.angularVelocity = 0
            node.position = spawnPosition(diameter: node.diameter, fromTop: true)
        }
    }

    // MARK: 倾斜重力

    /// Starts or stops device-driven gravity while preserving a downward fallback.
    ///
    /// Passing `true` starts sampling only when motion is enabled in the configuration and the
    /// source is available. Every disabled or unavailable path stops sampling and restores the
    /// configured downward gravity.
    ///
    /// - Parameter enabled: Whether device-driven gravity is currently desired.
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

    /// Selects the topmost ball node at a scene point.
    ///
    /// - Parameter point: The tap location in scene coordinates.
    public func handleTap(atScenePoint point: CGPoint) {
        let hit = nodes(at: point)
            .compactMap { $0 as? IGravityBallNode }
            .max(by: { $0.zPosition < $1.zPosition })
        hit?.onSelect()
    }
}
