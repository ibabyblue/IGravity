//
//  MotionGravityDriver.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import CoreGraphics
import CoreMotion

/// Pure functions for mapping device-gravity samples into scene gravity vectors.
public enum GravityMapping {
    /// Linearly scales device gravity into SpriteKit scene coordinates.
    ///
    /// Both coordinate systems use an upward-positive y-axis, so the mapping does not invert axes.
    ///
    /// - Parameters:
    ///   - deviceGX: The device gravity component along the x-axis.
    ///   - deviceGY: The device gravity component along the y-axis.
    ///   - strength: The desired magnitude scale for the scene vector.
    /// - Returns: The scaled gravity vector in scene coordinates.
    public static func sceneGravity(deviceGX: Double, deviceGY: Double, strength: CGFloat) -> CGVector {
        CGVector(dx: CGFloat(deviceGX) * strength, dy: CGFloat(deviceGY) * strength)
    }
}

/// A source of device-gravity samples that can be replaced for deterministic testing.
public protocol MotionSource: AnyObject {
    /// Whether the source can currently provide motion samples.
    var isAvailable: Bool { get }

    /// Starts delivering gravity components to a handler.
    ///
    /// - Parameter handler: A closure that receives x-axis and y-axis device gravity components.
    func start(_ handler: @escaping (_ gx: Double, _ gy: Double) -> Void)

    /// Stops delivering motion samples.
    func stop()
}

/// A Core Motion source that reads the x and y components of `deviceMotion.gravity`.
public final class CoreMotionSource: MotionSource {
    /// The Core Motion manager that owns the device-motion update stream.
    private let manager = CMMotionManager()

    /// Creates a source configured to request device-motion updates at 60 hertz.
    public init() { manager.deviceMotionUpdateInterval = 1.0 / 60.0 }

    /// Whether Core Motion reports device-motion data as available.
    public var isAvailable: Bool { manager.isDeviceMotionAvailable }

    /// Starts device-motion updates on the main operation queue.
    ///
    /// The method has no effect when device motion is unavailable.
    ///
    /// - Parameter handler: A closure that receives each sample's x and y gravity components.
    public func start(_ handler: @escaping (Double, Double) -> Void) {
        guard manager.isDeviceMotionAvailable else { return }
        manager.startDeviceMotionUpdates(to: .main) { motion, _ in
            guard let g = motion?.gravity else { return }
            handler(g.x, g.y)
        }
    }
    /// Stops the Core Motion device-motion update stream.
    public func stop() { manager.stopDeviceMotionUpdates() }
}

/// A driver that maps motion-source samples and forwards the resulting scene gravity.
public final class MotionGravityDriver {
    /// The injectable provider of raw device-gravity samples.
    private let source: MotionSource

    /// The magnitude used to scale raw gravity components.
    private let strength: CGFloat

    /// The action invoked with each mapped scene gravity vector.
    public var onGravity: ((CGVector) -> Void)?

    /// Creates a driver for a motion source and gravity magnitude.
    ///
    /// - Parameters:
    ///   - source: The provider of raw x and y device-gravity components.
    ///   - strength: The magnitude used to scale those components.
    public init(source: MotionSource, strength: CGFloat) {
        self.source = source
        self.strength = strength
    }

    /// Whether the underlying motion source can currently provide samples.
    public var isAvailable: Bool { source.isAvailable }

    /// Starts the motion source and forwards mapped samples through ``onGravity``.
    public func start() {
        source.start { [weak self] gx, gy in
            guard let self else { return }
            self.onGravity?(GravityMapping.sceneGravity(deviceGX: gx, deviceGY: gy, strength: self.strength))
        }
    }

    /// Stops the underlying motion source.
    public func stop() { source.stop() }
}
