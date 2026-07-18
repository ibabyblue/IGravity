# IGravity Example

IGravityDemo is the runnable UIKit and SwiftUI integration application shipped with IGravity. It
references the package at the repository root through a local Swift Package dependency, so it
always builds the current checkout and does not depend on a published version.

Return to the [IGravity README](../README.md), or open the module documentation for
[Core](../Sources/IGravityCore/IGravityCore.docc/IGravityCore.md),
[UIKit](../Sources/IGravityUIKit/IGravityUIKit.docc/IGravityUIKit.md), and
[SwiftUI](../Sources/IGravitySwiftUI/IGravitySwiftUI.docc/IGravitySwiftUI.md).

## Run the App

1. Open `Example/IGravityDemo.xcodeproj`.
2. Select the shared `IGravityDemo` scheme.
3. Run on an iOS 16.0 or newer simulator or device.

The app contains four scenarios:

- [UIKit](IGravityDemo/IGravityViewController.swift) — snapshots custom `UIView` content into
  gravity balls and forwards item selection.
- [SwiftUI](IGravityDemo/IGravityScreen.swift) — snapshots custom SwiftUI content and uses an
  `IGravityController` to replay drop-in.
- [UIKit Images](IGravityDemo/IGravityViewController.swift) — loads remote image balls through
  `setImageItems(_:imageURL:diameter:placeholderColor:)`.
- [SwiftUI Images](IGravityDemo/IGravityScreen.swift) — loads remote image balls with
  `IGravityImageView`.

The custom-content scenarios are self-contained. The two image scenarios request sample images
from `https://picsum.photos` when run; they display placeholders if the network is unavailable.
Tilt gravity requires a physical device because iOS Simulator does not provide Core Motion data.

## Tests

`IGravityDemoTests` verifies that the app exposes every public integration scenario and that its
remote sample catalog contains unique HTTPS URLs. Tests do not download images or access any other
external service.

Run tests on an installed simulator:

```bash
xcodebuild test \
  -project Example/IGravityDemo.xcodeproj \
  -scheme IGravityDemo \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.2' \
  CODE_SIGNING_ALLOWED=NO
```

## Command-Line Build

```bash
xcodebuild build \
  -project Example/IGravityDemo.xcodeproj \
  -scheme IGravityDemo \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO
```

## Regenerate the Project

The project is generated from `Example/project.yml` with XcodeGen 2.45.4 or newer:

```bash
xcodegen generate --spec Example/project.yml --project Example
```

Commit changes to both `project.yml` and the generated Xcode project. User-specific `xcuserdata`
remains ignored.
