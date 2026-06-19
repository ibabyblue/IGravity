//
//  MotionGravityDriver.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import CoreGraphics
import CoreMotion

/// 设备重力 → 场景重力向量的纯映射。SpriteKit 与设备坐标同为 y 向上，直接线性缩放。
public enum GravityMapping {
    public static func sceneGravity(deviceGX: Double, deviceGY: Double, strength: CGFloat) -> CGVector {
        CGVector(dx: CGFloat(deviceGX) * strength, dy: CGFloat(deviceGY) * strength)
    }
}

/// 抽象的运动数据源，便于测试注入。
public protocol MotionSource: AnyObject {
    var isAvailable: Bool { get }
    func start(_ handler: @escaping (_ gx: Double, _ gy: Double) -> Void)
    func stop()
}

/// CoreMotion 实现：从 deviceMotion.gravity 取 x/y。
public final class CoreMotionSource: MotionSource {
    private let manager = CMMotionManager()
    public init() { manager.deviceMotionUpdateInterval = 1.0 / 60.0 }
    public var isAvailable: Bool { manager.isDeviceMotionAvailable }
    public func start(_ handler: @escaping (Double, Double) -> Void) {
        guard manager.isDeviceMotionAvailable else { return }
        manager.startDeviceMotionUpdates(to: .main) { motion, _ in
            guard let g = motion?.gravity else { return }
            handler(g.x, g.y)
        }
    }
    public func stop() { manager.stopDeviceMotionUpdates() }
}

/// 把运动源的数据经映射后抛给消费者（通常是 scene.physicsWorld.gravity）。
public final class MotionGravityDriver {
    private let source: MotionSource
    private let strength: CGFloat
    public var onGravity: ((CGVector) -> Void)?

    public init(source: MotionSource, strength: CGFloat) {
        self.source = source
        self.strength = strength
    }

    public var isAvailable: Bool { source.isAvailable }

    public func start() {
        source.start { [weak self] gx, gy in
            guard let self else { return }
            self.onGravity?(GravityMapping.sceneGravity(deviceGX: gx, deviceGY: gy, strength: self.strength))
        }
    }

    public func stop() { source.stop() }
}
