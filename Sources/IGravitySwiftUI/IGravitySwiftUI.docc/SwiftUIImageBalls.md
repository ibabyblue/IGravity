# SwiftUI Image Balls

Use ``IGravityImageView`` when each item supplies a remote image URL and all balls share a fixed
diameter.

```swift
import IGravitySwiftUI
import SwiftUI

struct Profile: Hashable {
    let id: UUID
    let avatarURL: URL?
}

IGravityImageView(
    profiles,
    imageURL: { $0.avatarURL },
    diameter: 64,
    placeholderColor: IGravityRGBA(r: 0.9, g: 0.9, b: 0.9),
    onSelect: { profile in
        showProfile(profile.id)
    }
)
```

The view creates placeholder balls immediately, loads images with SDWebImage, aspect-fills each
successful image, and updates only the matching retained node.

## Handle URL and visibility changes

Use a stable `Hashable` identity that does not change with the URL. When a URL changes, IGravity
cancels its old operation, restores the placeholder, and rejects late results from the previous
URL. Removing an item also cancels its request.

When the SwiftUI view disappears, it pauses the scene, disables motion, and cancels in-flight image
operations. A later appearance starts any still-needed requests again; images already accepted for
the current URL remain installed.

## See Also

- <doc:SwiftUIGettingStarted>
- <doc:SwiftUIController>
- ``IGravityImageView``
