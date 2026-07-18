//
//  IGravityController.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import SwiftUI
import IGravityCore

/// A main-actor command handle for controlling the scene owned by a SwiftUI gravity view.
///
/// Pass an instance to ``IGravityView`` or ``IGravityImageView`` when imperative drop-in or motion
/// commands are needed. The controller keeps only a weak reference to the attached scene.
@MainActor
public final class IGravityController: ObservableObject {
    /// The scene currently attached by a SwiftUI gravity view.
    private weak var scene: IGravityScene?

    /// Whether the caller currently wants device-driven gravity to run.
    ///
    /// SwiftUI lifecycle callbacks consult this value so a later appearance or foreground event
    /// does not override an explicit call to ``stopMotion()``.
    public private(set) var motionDesired = true

    /// Creates an unattached controller whose initial motion preference is enabled.
    public init() {}

    /// Attaches the scene owned by a SwiftUI gravity view.
    ///
    /// - Parameter scene: The scene that receives subsequent commands.
    func attach(_ scene: IGravityScene) { self.scene = scene }

    /// Replays the attached scene's top-edge drop-in motion.
    public func dropIn() { scene?.dropIn() }

    /// Records an enabled motion preference and starts device-driven gravity when available.
    public func startMotion() { motionDesired = true; scene?.setMotionEnabled(true) }

    /// Records a disabled motion preference and restores downward scene gravity.
    public func stopMotion() { motionDesired = false; scene?.setMotionEnabled(false) }
}
