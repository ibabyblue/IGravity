//
//  RootTabController.swift
//  IGravityDemo
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import SwiftUI

/// 根 Tab 容器：UIKit 演示页 + SwiftUI 演示页。
final class RootTabController: UITabBarController {
    override func viewDidLoad() {
        super.viewDidLoad()

        // UIKit 演示页
        let uikit = UIKitGravityViewController()
        uikit.tabBarItem = UITabBarItem(title: "UIKit", image: UIImage(systemName: "square"), tag: 0)

        // SwiftUI 演示页，用 UIHostingController 桥接
        let swiftui = UIHostingController(rootView: SwiftUIGravityScreen())
        swiftui.tabBarItem = UITabBarItem(title: "SwiftUI", image: UIImage(systemName: "circle"), tag: 1)

        viewControllers = [uikit, swiftui]
    }
}
