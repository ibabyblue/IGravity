//
//  IGravityBallNode.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import SpriteKit

/// 单个球：圆形物理体 + 纹理；持有身份 token 与点击回调。
public final class IGravityBallNode: SKSpriteNode {
    public let token: AnyHashable
    public var onSelect: () -> Void

    public init(token: AnyHashable, texture: SKTexture, diameter: CGFloat,
         configuration: IGravityConfiguration, onSelect: @escaping () -> Void) {
        self.token = token
        self.onSelect = onSelect
        super.init(texture: texture, color: .clear, size: CGSize(width: diameter, height: diameter))
        let body = SKPhysicsBody(circleOfRadius: diameter / 2)
        body.restitution = configuration.restitution
        body.friction = configuration.friction
        body.linearDamping = configuration.linearDamping
        body.allowsRotation = true
        self.physicsBody = body
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
