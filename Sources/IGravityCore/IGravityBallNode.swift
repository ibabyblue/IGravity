//
//  IGravityBallNode.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import SpriteKit

/// 单个球：矢量圆形（`SKShapeNode`）+ 纹理填充；持有身份 token 与点击回调。
///
/// 用矢量圆而非「带透明角的纹理精灵」来决定轮廓：圆边由 GPU 抗锯齿的矢量路径保证一定圆，
/// 纹理只填充内部，避免真机上纹理 alpha 边缘出现毛刺 / 凸点。
public final class IGravityBallNode: SKShapeNode {
    public let token: AnyHashable
    public var onSelect: () -> Void
    /// 直径（点）。SKShapeNode 无 size，落点重播等逻辑用它。
    public let diameter: CGFloat

    public init(token: AnyHashable, texture: SKTexture, diameter: CGFloat,
                configuration: IGravityConfiguration, onSelect: @escaping () -> Void) {
        self.token = token
        self.onSelect = onSelect
        self.diameter = diameter
        super.init()

        let r = diameter / 2
        path = CGPath(ellipseIn: CGRect(x: -r, y: -r, width: diameter, height: diameter), transform: nil)
        fillTexture = texture
        fillColor = .white            // fillTexture 需要非 clear 的 fillColor 才会按原色显示
        strokeColor = .clear
        isAntialiased = true

        let body = SKPhysicsBody(circleOfRadius: r)
        body.restitution = configuration.restitution
        body.friction = configuration.friction
        body.linearDamping = configuration.linearDamping
        body.allowsRotation = true
        physicsBody = body
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
