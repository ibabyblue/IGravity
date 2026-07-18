# UIKit Image Balls

Let ``IGravityView`` load and cache remote images with SDWebImage while preserving gravity-ball
identity and physics state.

```swift
import IGravityUIKit

struct Profile: Hashable {
    let id: UUID
    let avatarURL: URL?
}

let gravityView = IGravityView<Profile>()

gravityView.onSelect = { profile in
    showProfile(profile.id)
}

gravityView.setImageItems(
    profiles,
    imageURL: { $0.avatarURL },
    diameter: 64,
    placeholderColor: .secondarySystemFill
)
```

Every ball appears immediately with the placeholder. A successful request aspect-fills the loaded
image into the square texture and refreshes only the matching retained node.

## Identity and request changes

Use a stable `Hashable` implementation based on model identity rather than mutable presentation
fields. When an item's URL changes, IGravity cancels its previous operation, restores the
placeholder, and rejects late results from the old URL. Removing an item also cancels its request.

Requests are canceled when the view is released. SDWebImage still owns its normal memory and disk
cache behavior, so later requests may complete from cache.

## See Also

- <doc:UIKitGettingStarted>
- ``IGravityView/setImageItems(_:imageURL:diameter:placeholderColor:)``
