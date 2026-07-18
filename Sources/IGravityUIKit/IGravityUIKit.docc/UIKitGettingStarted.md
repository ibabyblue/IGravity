# UIKit Getting Started

Create an ``IGravityView``, size it like an ordinary UIKit view, and provide one renderable view for
each stable item.

```swift
import IGravityUIKit
import UIKit

struct Tag: Hashable {
    let id: UUID
    let title: String
}

final class TagWallViewController: UIViewController {
    private let gravityView = IGravityView<Tag>()
    private let tags: [Tag]

    init(tags: [Tag]) {
        self.tags = tags
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        nil
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        gravityView.frame = view.bounds
        gravityView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(gravityView)

        gravityView.onSelect = { tag in
            print("Selected", tag.title)
        }

        gravityView.setItems(tags) { tag in
            let label = UILabel(frame: CGRect(x: 0, y: 0, width: 72, height: 72))
            label.text = tag.title
            label.textAlignment = .center
            label.backgroundColor = .systemBlue
            label.textColor = .white
            return label
        }
    }
}
```

The package snapshots each returned view into a texture. Its shortest side becomes the circular
ball diameter, so square content is the simplest choice. The vector ball node supplies the circular
edge; callers do not need to add corner radius or masking.

## Update and control the view

Call ``IGravityView/setItems(_:cellProvider:)`` again when data changes. Equal `Hashable` values are
treated as the same identity, and duplicate values use the first occurrence.

Use ``IGravityView/reloadData()`` after custom cell rendering inputs change without changing the
item collection. Use ``IGravityView/dropIn()``, ``IGravityView/startMotion()``, and
``IGravityView/stopMotion()`` for imperative control.

## See Also

- <doc:UIKitImageBalls>
- ``IGravityView``
- ``IGravityConfiguration``
