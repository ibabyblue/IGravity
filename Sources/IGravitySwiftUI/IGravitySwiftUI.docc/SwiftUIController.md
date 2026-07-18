# SwiftUI Controller

Use ``IGravityController`` when declarative data updates are not enough and surrounding SwiftUI
controls need to replay entry or change motion sampling.

```swift
import IGravitySwiftUI
import SwiftUI

struct ControlledTagWall: View {
    @StateObject private var controller = IGravityController()
    let tags: [Tag]

    var body: some View {
        VStack {
            IGravityView(tags, controller: controller) { tag in
                TagBall(tag: tag)
            }

            HStack {
                Button("Drop again") {
                    controller.dropIn()
                }
                Button("Start motion") {
                    controller.startMotion()
                }
                Button("Stop motion") {
                    controller.stopMotion()
                }
            }
        }
    }
}
```

The controller keeps a weak scene reference and is safe to create before the gravity view appears.
Its motion preference survives SwiftUI disappearance and application inactivity, preventing a later
appearance from overriding an explicit call to ``IGravityController/stopMotion()``.

The controller is optional. Omit it when selection callbacks and declarative item updates are the
only required interaction.

## See Also

- <doc:SwiftUIGettingStarted>
- <doc:SwiftUIImageBalls>
- ``IGravityController``
