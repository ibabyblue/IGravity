# IGravityCore

Build gravity-driven SpriteKit scenes with stable ball identity, configurable collision physics,
and optional device-motion input.

## Overview

IGravityCore owns the shared physics engine used by the UIKit and SwiftUI products. An
``IGravityScene`` reconciles ``IGravityBall`` values by token, preserving the position and physics
state of retained nodes while adding, removing, or refreshing only the affected balls.

Most applications should use the UIKit or SwiftUI wrapper. Import IGravityCore directly when you
need to host the SpriteKit scene yourself, inject a custom ``MotionSource``, or build a new platform
adapter.

## Topics

### Essentials

- <doc:PhysicsConfiguration>
- <doc:SceneLifecycle>
- ``IGravityConfiguration``
- ``IGravityBall``
- ``IGravityRGBA``

### Scene and Nodes

- ``IGravityScene``
- ``IGravityBallNode``

### Motion

- ``MotionSource``
- ``CoreMotionSource``
- ``MotionGravityDriver``
- ``GravityMapping``

### Reconciliation

- ``TokenDiff``
- ``diffTokens(current:incoming:)``
