# IGravityUIKit

Render custom UIKit content or remote images as gravity-driven, selectable balls.

## Overview

``IGravityView`` embeds a transparent SpriteKit scene in a UIKit view. Supply `Hashable` models and
either create one `UIView` per item or provide image URLs for package-owned SDWebImage loading.
Stable item identity lets retained balls preserve their node, position, and physics state across
updates.

The view manages scene sizing, application activity, motion sampling, hit testing, request
cancellation, and stale image results.

## Topics

### Getting Started

- <doc:UIKitGettingStarted>
- <doc:UIKitImageBalls>

### Views

- ``IGravityView``

### Shared Configuration

- ``IGravityConfiguration``
- ``IGravityRGBA``
