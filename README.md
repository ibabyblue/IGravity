# IGravity

A gravity physics ball-wall for iOS: balls fall, collide, and pile up under gravity. Tilt the
device to roll them in any direction. Tap a ball to fire a selection callback. Powered by
SpriteKit + CoreMotion. Available in both SwiftUI and UIKit flavors.

![iOS 16+](https://img.shields.io/badge/iOS-16%2B-blue)
![Swift 6.0](https://img.shields.io/badge/Swift-6.0%2B-orange)
![SPM](https://img.shields.io/badge/SPM-compatible-brightgreen)
![License](https://img.shields.io/badge/license-MIT-lightgrey)

## Features

- **Physics simulation** — balls fall from the top, bounce off walls and each other, and settle
  into a natural pile. Restitution, friction, and linear damping are all configurable.
- **Tilt gravity** — CoreMotion rotates the gravity vector as you tilt the device; balls roll to
  the low edge. Silently falls back to fixed downward gravity on simulators (no sensor).
- **Incremental diff** — updating items only removes balls whose token disappeared and adds new
  ones, preserving the resting state of unchanged balls.
- **Generic + closure-rendered cells** — `IGravityView<Item>`; you return any `UIView` or SwiftUI
  `View` per item. The package snapshots it into a texture and renders each ball as a **perfect
  circle** — your cell is clipped to the inscribed circle (a GPU-antialiased vector path, so it
  stays crisp), matching the circular physics body.
- **URL image balls** — pass image URLs directly; IGravity uses SDWebImage to load and cache images,
  then refreshes only the matching ball texture when each image finishes loading.
- **Drop-in animation** — new balls stagger-fall from the top; call `dropIn()` / `controller.dropIn()`
  to re-trigger at any time.
- **Background-safe** — the simulation pauses when the app resigns active (Control Center, lock
  screen, app switcher) and resumes smoothly, with no time jump, ball teleport, or dropped frames.
- **SwiftUI + UIKit** — both wrappers share the same `IGravityCore` physics engine.

## Requirements

| | Minimum |
|---|---|
| iOS | 16.0 |
| Swift | 6.0 |
| Xcode | 16.0 |

## Installation

### Swift Package Manager

In Xcode, choose **File → Add Package Dependencies** and enter the repository URL.

To add IGravity in `Package.swift`, declare the package dependency:

```swift
dependencies: [
    .package(url: "https://github.com/ibabyblue/IGravity", from: "0.2.1")
]
```

Then add one or both IGravity products to your target:

```swift
targets: [
    .target(
        name: "YourTarget",
        dependencies: [
            // Pick one or both:
            .product(name: "IGravity-UIKit", package: "IGravity"),
            .product(name: "IGravity-SwiftUI", package: "IGravity")
        ]
    )
]
```

`IGravity-Core` is pulled in automatically as a transitive dependency of either product.
`IGravity-UIKit` and `IGravity-SwiftUI` depend on SDWebImage for URL image loading.

## Documentation

The examples below are the shortest path to integration. For lifecycle behavior, identity rules,
image request handling, and module API navigation, use the DocC guides:

- **Core** — [IGravityCore](Sources/IGravityCore/IGravityCore.docc/IGravityCore.md)
  - [Physics Configuration](Sources/IGravityCore/IGravityCore.docc/PhysicsConfiguration.md)
  - [Scene Lifecycle](Sources/IGravityCore/IGravityCore.docc/SceneLifecycle.md)
- **UIKit** — [IGravityUIKit](Sources/IGravityUIKit/IGravityUIKit.docc/IGravityUIKit.md)
  - [UIKit Getting Started](Sources/IGravityUIKit/IGravityUIKit.docc/UIKitGettingStarted.md)
  - [UIKit Image Balls](Sources/IGravityUIKit/IGravityUIKit.docc/UIKitImageBalls.md)
- **SwiftUI** — [IGravitySwiftUI](Sources/IGravitySwiftUI/IGravitySwiftUI.docc/IGravitySwiftUI.md)
  - [SwiftUI Getting Started](Sources/IGravitySwiftUI/IGravitySwiftUI.docc/SwiftUIGettingStarted.md)
  - [SwiftUI Image Balls](Sources/IGravitySwiftUI/IGravitySwiftUI.docc/SwiftUIImageBalls.md)
  - [SwiftUI Controller](Sources/IGravitySwiftUI/IGravitySwiftUI.docc/SwiftUIController.md)
- **Runnable integration** — [IGravity Example](Example/README.md)

## Usage

### UIKit

```swift
import IGravityUIKit

final class TagWallViewController: UIViewController {
    private let gravity = IGravityView<Tag>()

    override func viewDidLoad() {
        super.viewDidLoad()
        gravity.frame = view.bounds
        gravity.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(gravity)

        gravity.onSelect = { tag in print("tapped:", tag.name) }

        gravity.setItems(tags) { tag in
            let label = PillLabel(tag.name)   // your own UIView subclass
            return label
        }
    }
}
```

`Item` must conform to `Hashable`. Balls are diff'd by hash token — duplicate tokens are silently
deduplicated (first one wins).

For URL-backed image balls, let IGravity load images with SDWebImage and refresh each ball texture
automatically:

```swift
gravity.setImageItems(users, imageURL: { $0.avatarURL }, diameter: 56)
```

### SwiftUI

```swift
import IGravitySwiftUI

struct TagWallView: View {
    @StateObject private var controller = IGravityController()
    let tags: [Tag]

    var body: some View {
        VStack {
            IGravityView(tags, controller: controller, onSelect: { print("tapped:", $0.name) }) { tag in
                Text(tag.name)
                    .padding(.horizontal, 12)
                    .background(Capsule().fill(Color.accentColor.opacity(0.15)))
                    .frame(height: 36)
            }
            Button("Drop again") { controller.dropIn() }
        }
    }
}
```

`IGravityController` is optional — omit it if you don't need programmatic control.

For SwiftUI URL-backed image balls:

```swift
IGravityImageView(users,
                  imageURL: { $0.avatarURL },
                  diameter: 56,
                  controller: controller,
                  onSelect: { print("tapped:", $0.name) })
```

## Configuration

Pass a customised `IGravityConfiguration` to the view initialiser. All fields have sensible
defaults and the zero-argument `init()` is ready to use.

```swift
var config = IGravityConfiguration()
config.gravityStrength   = 9.8
config.restitution       = 0.3
config.motionEnabled     = true
let gravity = IGravityView<Tag>(configuration: config)
```

| Field | Type | Default | Description |
|---|---|---|---|
| `gravityStrength` | `CGFloat` | `9.8` | Gravity acceleration magnitude (points/s²) |
| `restitution` | `CGFloat` | `0.3` | Bounce coefficient, 0 (no bounce) … 1 (fully elastic) |
| `friction` | `CGFloat` | `0.4` | Surface friction coefficient |
| `linearDamping` | `CGFloat` | `0.1` | Linear damping that suppresses perpetual rolling |
| `dropInEnabled` | `Bool` | `true` | Animate new balls falling from the top on data update |
| `dropStaggerWindow` | `CGFloat` | `0.4` | Each ball starts falling at a random offset in [0, window] seconds |
| `motionEnabled` | `Bool` | `true` | Enable CoreMotion tilt gravity |
| `wallsEnabled` | `Bool` | `true` | Invisible boundary walls keep balls inside the view |
| `sceneBackground` | `IGravityRGBA` | `.clear` | Scene background color (transparent by default) |

## IGravityController (SwiftUI)

```swift
public final class IGravityController: ObservableObject {
    public func dropIn()        // re-drop all balls from the top
    public func startMotion()   // resume CoreMotion tilt gravity
    public func stopMotion()    // pause CoreMotion
}
```

## Notes and Caveats

- **Two rendering modes** — custom cell APIs snapshot your fully-rendered `UIView` / SwiftUI `View`
  into a SpriteKit texture. URL image APIs load through SDWebImage and update the matching ball
  texture automatically when the image is ready.

- **Balls are always circular** — your cell is clipped to the inscribed circle (diameter =
  `min(cellWidth, cellHeight)`) so the visible ball exactly matches the circular physics body.
  A plain square cell is fine; you don't need to round it yourself.

- **Item must be uniquely Hashable** — IGravity diffs items by `Hashable` identity. If duplicate
  equal items are supplied, only one ball will appear (first-write-wins). Make sure your `Item`
  type has a stable `Hashable` implementation.

- **Tilt gravity requires a real device** — the iOS Simulator has no motion sensor. When
  CoreMotion is unavailable, IGravity silently falls back to fixed downward gravity
  (`gravityStrength` applied along −Y). No error is thrown and no UI feedback is shown.

- **Suggested ball count ≤ 40** — SpriteKit physics scales well to small-to-medium counts.
  Beyond ~40 balls the simulation becomes visually cluttered and frame rate may drop on older
  devices. There is no hard limit, but 20–30 is the sweet spot.

- **SpriteKit + CoreMotion + SDWebImage** — the package links `SpriteKit.framework`,
  `CoreMotion.framework`, and SDWebImage for URL image loading.

- **iOS 16+ only** — the SwiftUI wrapper snapshots cells with `ImageRenderer`, which was
  introduced in iOS 16. The UIKit wrapper also targets iOS 16 for API consistency.

## Example Application

Open `Example/IGravityDemo.xcodeproj` and run the shared `IGravityDemo` scheme on a simulator or
device. The app references the package through the local repository path and remains outside the
library products and targets. See [Example/README.md](Example/README.md) for build and test commands.

The app has four tabs, each filling the screen so balls pile at the very bottom, with a floating
"重新掉落 / Drop again" button:

- **UIKit** — [custom UIKit cells](Example/IGravityDemo/IGravityViewController.swift) fall and pile
  up; tap a ball to see an alert with its index.
- **SwiftUI** — [custom SwiftUI cells](Example/IGravityDemo/IGravityScreen.swift) use an
  `IGravityController`; tap a ball to see an alert.
- **UIKit Images** — [URL-backed UIKit image balls](Example/IGravityDemo/IGravityViewController.swift)
  use `setImageItems(_:imageURL:diameter:)`; tap a ball to see its URL.
- **SwiftUI Images** — [URL-backed SwiftUI image balls](Example/IGravityDemo/IGravityScreen.swift)
  use `IGravityImageView`; tap a ball to see its URL.

Tilt gravity is active on device; the simulator shows fixed downward gravity.

## Out of Scope

- macOS / Mac Catalyst
- CocoaPods (SPM only)
