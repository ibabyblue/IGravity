//
//  UIKitGravityViewController.swift
//  IGravityDemo
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import IGravityUIKit

/// UIKit 演示页：20 个彩色圆形球掉落堆叠，点击弹出 Alert 显示球编号。
final class UIKitGravityViewController: UIViewController {

    // IGravityView 泛型参数为数据 Item 类型
    private let gravity = IGravityView<Int>()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        // 铺满父视图
        gravity.frame = view.bounds
        gravity.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(gravity)

        // 点击球回调
        gravity.onSelect = { [weak self] id in
            let a = UIAlertController(title: "选中 \(id)", message: nil, preferredStyle: .alert)
            a.addAction(.init(title: "OK", style: .default))
            self?.present(a, animated: true)
        }

        // 提供 20 个 Int 作为数据，cell 为对应色相的圆形视图
        gravity.setItems(Array(0..<20)) { id in
            let v = UIView(frame: CGRect(x: 0, y: 0, width: 56, height: 56))
            v.backgroundColor = UIColor(hue: CGFloat(id) / 20, saturation: 0.7, brightness: 0.9, alpha: 1)
            v.layer.cornerRadius = 28
            v.clipsToBounds = true
            return v
        }
    }
}
