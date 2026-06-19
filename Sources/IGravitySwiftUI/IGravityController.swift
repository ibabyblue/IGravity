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

    public init() {}

    func attach(_ scene: IGravityScene) { self.scene = scene }

    public func dropIn() { scene?.dropIn() }
    public func startMotion() { scene?.setMotionEnabled(true) }
    public func stopMotion() { scene?.setMotionEnabled(false) }
}
