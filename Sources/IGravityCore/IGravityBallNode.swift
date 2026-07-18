//
//  IGravityBallNode.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import SpriteKit

/// A circular SpriteKit node that renders one gravity ball and retains its identity.
///
/// The node uses an antialiased vector path for its outline and limits the supplied texture to the
/// shape's fill. This avoids relying on transparent texture corners to define a circular edge.
public final class IGravityBallNode: SKShapeNode {
    /// The stable identity used by the scene to retain and locate this node.
    public let token: AnyHashable

    /// The action invoked when the scene selects this node.
    public var onSelect: () -> Void

    /// The current diameter, in points.
    ///
    /// `SKShapeNode` has no intrinsic `size`, so scene layout and drop-in replay use this value.
    public private(set) var diameter: CGFloat

    /// The physics coefficients applied whenever this node creates a collision body.
    private let configuration: IGravityConfiguration

    /// Creates a textured circular node and its matching physics body.
    ///
    /// - Parameters:
    ///   - token: The stable identity of the represented ball.
    ///   - texture: The texture drawn inside the circular path.
    ///   - diameter: The node's diameter, in points.
    ///   - configuration: The physics coefficients applied to the node.
    ///   - onSelect: The action invoked when the scene selects the node.
    public init(token: AnyHashable, texture: SKTexture, diameter: CGFloat,
                configuration: IGravityConfiguration, onSelect: @escaping () -> Void) {
        self.token = token
        self.onSelect = onSelect
        self.diameter = diameter
        self.configuration = configuration
        super.init()

        updatePath(diameter: diameter)
        fillTexture = texture
        fillColor = .white            // fillTexture 需要非 clear 的 fillColor 才会按原色显示
        strokeColor = .clear
        isAntialiased = true

        physicsBody = makePhysicsBody(diameter: diameter)
    }

    /// Replaces the rendered texture and, when needed, rebuilds the node for a new diameter.
    ///
    /// Rebuilding the physics body preserves the node's current linear and angular velocity.
    ///
    /// - Parameters:
    ///   - texture: The new texture drawn inside the circular path.
    ///   - diameter: The new diameter, in points.
    public func updateTexture(_ texture: SKTexture, diameter: CGFloat) {
        fillTexture = texture
        guard diameter != self.diameter else { return }

        let velocity = physicsBody?.velocity
        let angularVelocity = physicsBody?.angularVelocity
        self.diameter = diameter
        updatePath(diameter: diameter)
        let body = makePhysicsBody(diameter: diameter)
        if let velocity { body.velocity = velocity }
        if let angularVelocity { body.angularVelocity = angularVelocity }
        physicsBody = body
    }

    /// Rebuilds the circular shape path for the supplied diameter.
    ///
    /// - Parameter diameter: The new diameter of the node, in points.
    private func updatePath(diameter: CGFloat) {
        let r = diameter / 2
        path = CGPath(ellipseIn: CGRect(x: -r, y: -r, width: diameter, height: diameter), transform: nil)
    }

    /// Creates a circular physics body using the node's configured coefficients.
    ///
    /// - Parameter diameter: The diameter of the body, in points.
    /// - Returns: A rotation-enabled circular physics body.
    private func makePhysicsBody(diameter: CGFloat) -> SKPhysicsBody {
        let body = SKPhysicsBody(circleOfRadius: diameter / 2)
        body.restitution = configuration.restitution
        body.friction = configuration.friction
        body.linearDamping = configuration.linearDamping
        body.allowsRotation = true
        return body
    }

    @available(*, unavailable)
    /// Storyboard and archive construction are unavailable because a ball requires typed content.
    ///
    /// - Parameter coder: The decoder supplied by SpriteKit.
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
