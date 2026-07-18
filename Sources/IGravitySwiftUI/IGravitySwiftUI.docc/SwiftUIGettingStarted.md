# SwiftUI Getting Started

Build a gravity wall by supplying stable models and a view builder for each ball.

```swift
import IGravitySwiftUI
import SwiftUI

struct Tag: Hashable {
    let id: UUID
    let title: String
}

struct TagWall: View {
    let tags: [Tag]

    var body: some View {
        IGravityView(tags, onSelect: { tag in
            print("Selected", tag.title)
        }) { tag in
            Text(tag.title)
                .foregroundStyle(.white)
                .frame(width: 72, height: 72)
                .background(.blue)
        }
    }
}
```

IGravity snapshots the built view with `ImageRenderer`. Give the content an explicit positive size;
the snapshot's pixel width and display scale determine the ball diameter. The SpriteKit node
provides the circular edge, so the content itself does not need circular clipping.

## Update identity safely

SwiftUI data changes automatically reconcile the scene. Equal `Hashable` values represent the same
ball, and duplicate values use their first occurrence. Keep identity stable while presentation
values change so retained balls preserve their position and physics state.

## Configure the scene

Pass ``IGravityConfiguration`` during initialization. The scene is long-lived, so configuration is
captured when SwiftUI creates the view's state holder.

## See Also

- <doc:SwiftUIImageBalls>
- <doc:SwiftUIController>
- ``IGravityView``
