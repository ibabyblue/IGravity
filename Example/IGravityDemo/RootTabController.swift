//
//  RootTabController.swift
//  IGravityDemo
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import SwiftUI

/// 根 Tab 容器：UIKit/SwiftUI 自定义 cell 演示页 + URL 图片演示页。
final class RootTabController: UITabBarController {
    override func viewDidLoad() {
        super.viewDidLoad()

        // UIKit 演示页
        let uikit = IGravityViewController()
        uikit.tabBarItem = UITabBarItem(title: "UIKit", image: UIImage(systemName: "square"), tag: 0)

        // SwiftUI 演示页，用 UIHostingController 桥接
        let swiftui = UIHostingController(rootView: IGravityScreen())
        swiftui.tabBarItem = UITabBarItem(title: "SwiftUI", image: UIImage(systemName: "circle"), tag: 1)

        let uikitImages = IGravityImageViewController()
        uikitImages.tabBarItem = UITabBarItem(title: "UIKit Images", image: UIImage(systemName: "photo"), tag: 2)

        let swiftuiImages = UIHostingController(rootView: IGravityImageScreen())
        swiftuiImages.tabBarItem = UITabBarItem(title: "SwiftUI Images", image: UIImage(systemName: "photo.circle"), tag: 3)

        viewControllers = [uikit, swiftui, uikitImages, swiftuiImages]
    }
}

struct DemoImageItem: Hashable {
    let id: Int
    let url: URL

    static let samples: [DemoImageItem] = (0..<20).map { index in
        DemoImageItem(
            id: index,
            url: URL(string: "https://picsum.photos/seed/igravity-\(index)/160/160")!
        )
    }
}
