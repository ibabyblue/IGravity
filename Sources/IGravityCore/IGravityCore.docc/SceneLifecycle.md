# Scene Lifecycle

Create one long-lived ``IGravityScene``, keep its size synchronized with the host view, and
reconcile data through stable ball tokens.

## Create and size a scene

```swift
let scene = IGravityScene(configuration: configuration)
scene.size = hostView.bounds.size
scene.scaleMode = .resizeFill
```

The UIKit and SwiftUI products manage scene ownership and sizing automatically. A custom adapter
must keep `scene.size` aligned with its drawable area so boundaries, hit testing, and spawn points
use the correct coordinates.

## Reconcile balls

```swift
let balls = models.map { model in
    IGravityBall(
        token: model.id,
        cgImage: model.texture,
        diameter: model.diameter,
        onSelect: { select(model) }
    )
}

scene.applyBalls(balls)
```

Tokens are stable identity. Retained tokens keep the same node and physics position while their
texture, diameter, and selection action refresh. Duplicate incoming tokens use the first value.

Use ``IGravityScene/updateBall(token:cgImage:diameter:)`` when an asynchronous resource finishes
and only one retained ball needs a new texture.

## Control motion and entry

Call ``IGravityScene/setMotionEnabled(_:)`` while the host is visible and active. Disabling motion
stops the source and restores fixed downward gravity. Call ``IGravityScene/dropIn()`` to clear ball
velocities and replay the top-entry motion.

## Pause with the host lifecycle

The scene suppresses abnormally large physics time steps, but a custom adapter should still set
`scene.isPaused` and disable motion while its application or view is inactive. The package's UIKit
and SwiftUI wrappers already perform this lifecycle coordination.

## See Also

- <doc:PhysicsConfiguration>
- ``IGravityScene``
- ``IGravityBall``
- ``MotionSource``
