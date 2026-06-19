//
//  IGravityController.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import SwiftUI
import IGravityCore

/// SwiftUI 命令式控制句柄：持有底层 scene 的弱引用，转发 dropIn/startMotion/stopMotion。
@MainActor
public final class IGravityController: ObservableObject {
    private weak var scene: IGravityScene?

    /// 记录用户对 motion 的意愿，防止 onAppear 覆盖显式 stopMotion() 的结果。
    public private(set) var motionDesired = true

    public init() {}

    /// 由 IGravityView 在 onAppear 时绑定，外部请勿直接调用。
    func attach(_ scene: IGravityScene) { self.scene = scene }

    public func dropIn() { scene?.dropIn() }
    public func startMotion() { motionDesired = true; scene?.setMotionEnabled(true) }
    public func stopMotion() { motionDesired = false; scene?.setMotionEnabled(false) }
}
