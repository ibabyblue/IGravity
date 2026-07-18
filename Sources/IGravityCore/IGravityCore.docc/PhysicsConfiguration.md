# Physics Configuration

Tune gravity, collision behavior, entry placement, motion input, boundaries, and appearance with
``IGravityConfiguration``.

## Start with the defaults

The zero-argument initializer creates a complete configuration:

```swift
var configuration = IGravityConfiguration()
configuration.gravityStrength = 9.8
configuration.restitution = 0.3
configuration.friction = 0.4
configuration.linearDamping = 0.1
configuration.dropInEnabled = true
configuration.dropStaggerWindow = 0.4
configuration.motionEnabled = true
configuration.wallsEnabled = true
configuration.sceneBackground = .clear
```

Pass the configuration when creating a UIKit or SwiftUI gravity view. A scene captures the
configuration at initialization; create a new view or scene when configuration values must change.

## Choose collision values

`restitution` controls bounce, `friction` controls surface resistance, and `linearDamping` reduces
persistent movement. The defaults favor a short bounce followed by a stable pile. Values outside
the conventional ranges accepted by SpriteKit are not normalized by IGravity.

## Configure entry placement

With `dropInEnabled` enabled, newly added balls spawn in a constrained band near the top of the
scene. `dropStaggerWindow` controls the vertical spread used to stagger their entry. Calling
``IGravityScene/dropIn()`` always replays the top-entry path, regardless of `dropInEnabled`.

## Configure motion and boundaries

`motionEnabled` allows device gravity to replace fixed downward gravity when motion data is
available. `wallsEnabled` creates a closed edge loop around the scene. On simulators and other
devices without motion data, the scene continues with fixed downward gravity.

## See Also

- <doc:SceneLifecycle>
- ``IGravityConfiguration``
- ``IGravityRGBA``
