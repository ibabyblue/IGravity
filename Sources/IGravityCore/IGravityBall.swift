//
//  IGravityBall.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import CoreGraphics

/// A complete description of one ball rendered by an ``IGravityScene``.
///
/// The stable ``token`` lets a scene retain the same SpriteKit node across data updates while
/// replacing its rendered content and selection action.
public struct IGravityBall {
    /// The stable identity used to diff and locate the ball.
    public let token: AnyHashable

    /// The image used as the ball's circular texture.
    public let cgImage: CGImage

    /// The ball's diameter, in points.
    public let diameter: CGFloat

    /// The action invoked when the scene selects the ball.
    public let onSelect: () -> Void

    /// Creates a ball description for the gravity scene.
    ///
    /// - Parameters:
    ///   - token: The stable identity used across scene updates.
    ///   - cgImage: The image to draw inside the circular ball.
    ///   - diameter: The ball's diameter, in points.
    ///   - onSelect: The action to invoke when the user selects the ball.
    public init(token: AnyHashable, cgImage: CGImage, diameter: CGFloat, onSelect: @escaping () -> Void) {
        self.token = token
        self.cgImage = cgImage
        self.diameter = diameter
        self.onSelect = onSelect
    }
}
