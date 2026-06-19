//
//  IGravityBall.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import CoreGraphics

/// 引擎输入模型：一个球的身份、纹理来源、直径与点击回调。
public struct IGravityBall {
    public let token: AnyHashable
    public let cgImage: CGImage
    public let diameter: CGFloat
    public let onSelect: () -> Void

    public init(token: AnyHashable, cgImage: CGImage, diameter: CGFloat, onSelect: @escaping () -> Void) {
        self.token = token
        self.cgImage = cgImage
        self.diameter = diameter
        self.onSelect = onSelect
    }
}
