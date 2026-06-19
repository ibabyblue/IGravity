//
//  SceneDelegate.swift
//  IGravityDemo
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        // 以 RootTabController 作为根控制器启动
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = RootTabController()
        window.makeKeyAndVisible()
        self.window = window
    }
}
