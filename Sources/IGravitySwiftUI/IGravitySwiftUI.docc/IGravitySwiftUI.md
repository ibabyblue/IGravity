# IGravitySwiftUI

Render custom SwiftUI content or remote images as gravity-driven, selectable balls.

## Overview

Use ``IGravityView`` for arbitrary SwiftUI content and ``IGravityImageView`` for package-owned
SDWebImage loading. Both views preserve a long-lived SpriteKit scene across SwiftUI reconstruction,
reconcile items by stable `Hashable` identity, and coordinate rendering and motion with visibility.

Pass an optional ``IGravityController`` when the surrounding UI needs imperative drop-in or motion
commands.

## Topics

### Getting Started

- <doc:SwiftUIGettingStarted>
- <doc:SwiftUIImageBalls>
- <doc:SwiftUIController>

### Views and Control

- ``IGravityView``
- ``IGravityImageView``
- ``IGravityController``

### Shared Configuration

- ``IGravityConfiguration``
- ``IGravityRGBA``
