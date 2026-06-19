//
//  IGravityConfiguration.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import CoreGraphics

/// 重力球的物理、入场、传感器与外观配置。所有字段都有合理默认值。
public struct IGravityConfiguration: Sendable {
    /// 重力加速度量级。
    public var gravityStrength: CGFloat = 9.8
    /// 碰撞回弹系数 0...1。
    public var restitution: CGFloat = 0.3
    /// 摩擦系数。
    public var friction: CGFloat = 0.4
    /// 线性阻尼，抑制永久滚动。
    public var linearDamping: CGFloat = 0.1
    /// 数据变更时新球从顶部错峰掉落。
    public var dropInEnabled: Bool = true
    /// 各球起落时刻在 [0, window] 内随机分布（秒）。
    public var dropStaggerWindow: CGFloat = 0.4
    /// 启用 CoreMotion，倾斜手机改变重力方向。
    public var motionEnabled: Bool = true
    /// 容器四壁碰撞，防止球飞出。
    public var wallsEnabled: Bool = true
    /// 场景背景色（默认透明）。
    public var sceneBackground: IGravityRGBA = .clear

    public init() {}
}
