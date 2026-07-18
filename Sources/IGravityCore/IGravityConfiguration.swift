//
//  IGravityConfiguration.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import CoreGraphics

/// The physics, entry animation, motion, boundary, and appearance settings for a gravity scene.
///
/// Every property has a usable default, so an empty initialization creates a downward-gravity
/// scene with motion sensing, collision walls, staggered drop-in, and a transparent background.
public struct IGravityConfiguration: Sendable {
    /// The magnitude used when mapping downward or device gravity into scene coordinates.
    public var gravityStrength: CGFloat = 9.8

    /// The collision restitution coefficient, typically in the closed range `0...1`.
    public var restitution: CGFloat = 0.3

    /// The friction coefficient applied to balls and container walls.
    public var friction: CGFloat = 0.4

    /// The linear damping used to reduce persistent rolling and translation.
    public var linearDamping: CGFloat = 0.1

    /// Whether newly added balls spawn near the top and fall into the scene.
    public var dropInEnabled: Bool = true

    /// The value that controls the vertical spread of staggered top-edge spawn positions.
    ///
    /// The scene converts this value into a point span while constraining every ball to the closed
    /// container bounds.
    public var dropStaggerWindow: CGFloat = 0.4

    /// Whether callers may use Core Motion to change gravity by tilting the device.
    public var motionEnabled: Bool = true

    /// Whether the scene creates collision edges around all four container sides.
    public var wallsEnabled: Bool = true

    /// The platform-independent scene background color.
    public var sceneBackground: IGravityRGBA = .clear

    /// Creates a configuration with the package defaults.
    public init() {}
}
