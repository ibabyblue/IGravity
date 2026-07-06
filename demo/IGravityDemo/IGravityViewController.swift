//
//  IGravityViewController.swift
//  IGravityDemo
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import IGravityUIKit

/// UIKit 演示页：20 个彩色圆形球掉落堆叠，点击弹出 Alert 显示球编号。
final class IGravityViewController: UIViewController {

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
        // cell 给纯方形即可——组件用矢量圆裁成球（无需自己设圆角）。
        gravity.setItems(Array(0..<20)) { id in
            let v = UIView(frame: CGRect(x: 0, y: 0, width: 56, height: 56))
            v.backgroundColor = UIColor(hue: CGFloat(id) / 20, saturation: 0.7, brightness: 0.9, alpha: 1)
            return v
        }

        // 重新掉落按钮（与 SwiftUI 页对齐）：浮层胶囊样式，避免与底部球堆混在一起。
        var config = UIButton.Configuration.filled()
        config.title = "重新掉落"
        config.cornerStyle = .capsule
        config.baseBackgroundColor = .systemBackground
        config.baseForegroundColor = .tintColor
        config.contentInsets = .init(top: 10, leading: 20, bottom: 10, trailing: 20)
        let dropButton = UIButton(configuration: config)
        dropButton.translatesAutoresizingMaskIntoConstraints = false
        dropButton.layer.shadowColor = UIColor.black.cgColor
        dropButton.layer.shadowOpacity = 0.15
        dropButton.layer.shadowRadius = 6
        dropButton.layer.shadowOffset = CGSize(width: 0, height: 2)
        dropButton.addAction(UIAction { [weak gravity] _ in gravity?.dropIn() }, for: .touchUpInside)
        view.addSubview(dropButton)
        NSLayoutConstraint.activate([
            dropButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            dropButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
        ])
    }
}

/// UIKit 图片演示页：传入 URL，IGravityView 内部用 SDWebImage 异步加载并刷新对应球纹理。
final class IGravityImageViewController: UIViewController {

    private let gravity = IGravityView<DemoImageItem>()
    private let items = DemoImageItem.samples

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        gravity.frame = view.bounds
        gravity.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(gravity)

        gravity.onSelect = { [weak self] item in
            let alert = UIAlertController(title: "选中图片 \(item.id)", message: item.url.absoluteString, preferredStyle: .alert)
            alert.addAction(.init(title: "OK", style: .default))
            self?.present(alert, animated: true)
        }

        gravity.setImageItems(
            items,
            imageURL: { $0.url },
            diameter: 64,
            placeholderColor: UIColor(white: 0.88, alpha: 1)
        )

        var config = UIButton.Configuration.filled()
        config.title = "重新掉落"
        config.cornerStyle = .capsule
        config.baseBackgroundColor = .systemBackground
        config.baseForegroundColor = .tintColor
        config.contentInsets = .init(top: 10, leading: 20, bottom: 10, trailing: 20)
        let dropButton = UIButton(configuration: config)
        dropButton.translatesAutoresizingMaskIntoConstraints = false
        dropButton.layer.shadowColor = UIColor.black.cgColor
        dropButton.layer.shadowOpacity = 0.15
        dropButton.layer.shadowRadius = 6
        dropButton.layer.shadowOffset = CGSize(width: 0, height: 2)
        dropButton.addAction(UIAction { [weak gravity] _ in gravity?.dropIn() }, for: .touchUpInside)
        view.addSubview(dropButton)
        NSLayoutConstraint.activate([
            dropButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            dropButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
        ])
    }
}
