//
//  IGravityView.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import SpriteKit
import IGravityCore

/// 重力物理球墙（UIKit）：球受重力掉落、碰撞堆叠，倾斜手机随重力滚动，点击回调。
/// 节点视图由使用方提供，组件不加载图片。
///
/// ```swift
/// let view = IGravityView<Sneaker>()
/// view.onSelect = { router.push($0) }
/// view.setItems(sneakers) { BallCell($0) }
/// ```
public final class IGravityView<Item: Hashable>: UIView {

    public var onSelect: ((Item) -> Void)?

    private let configuration: IGravityConfiguration
    private let skView = SKView()
    private let scene: IGravityScene
    private var items: [Item] = []
    private var cellProvider: ((Item) -> UIView)?
    private var motionDesired = true

    public init(configuration: IGravityConfiguration = .init()) {
        self.configuration = configuration
        self.scene = IGravityScene(configuration: configuration)
        super.init(frame: .zero)
        commonInit()
    }

    @available(*, unavailable)
    public required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func commonInit() {
        backgroundColor = .clear
        skView.backgroundColor = .clear
        skView.allowsTransparency = true
        skView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(skView)
        NSLayoutConstraint.activate([
            skView.topAnchor.constraint(equalTo: topAnchor),
            skView.bottomAnchor.constraint(equalTo: bottomAnchor),
            skView.leadingAnchor.constraint(equalTo: leadingAnchor),
            skView.trailingAnchor.constraint(equalTo: trailingAnchor),
        ])
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTapGesture(_:)))
        addGestureRecognizer(tap)

        // 应用 active 状态变化（含下拉控制中心/通知中心这类 inactive 但未进后台的情况）：
        // 用 scene.isPaused 暂停/恢复仿真。SKScene.isPaused 会正确扣除暂停时长，恢复时
        // 不会把整段 inactive 时间当成一帧的巨大 dt 去积分，从而避免物理跳变→深穿透→求解器抖动掉帧。
        NotificationCenter.default.addObserver(
            self, selector: #selector(appWillResignActive),
            name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(appDidBecomeActive),
            name: UIApplication.didBecomeActiveNotification, object: nil)
    }

    deinit { NotificationCenter.default.removeObserver(self) }

    @objc private func appWillResignActive() {
        scene.isPaused = true
        scene.setMotionEnabled(false)
    }

    @objc private func appDidBecomeActive() {
        guard window != nil else { return }
        scene.isPaused = false
        scene.setMotionEnabled(motionDesired)
    }

    public func setItems(_ items: [Item], cellProvider: @escaping (Item) -> UIView) {
        self.items = items
        self.cellProvider = cellProvider
        rebuild()
    }

    public func reloadData() { rebuild() }

    public func startMotion() { motionDesired = true; scene.setMotionEnabled(true) }
    public func stopMotion() { motionDesired = false; scene.setMotionEnabled(false) }
    public func dropIn() { scene.dropIn() }

    public override func layoutSubviews() {
        super.layoutSubviews()
        if skView.scene == nil, bounds.width > 0, bounds.height > 0 {
            scene.size = bounds.size
            skView.presentScene(scene)
            if scene.ballCount > 0 { scene.dropIn() }
        } else {
            scene.size = bounds.size
        }
    }

    public override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil {
            scene.isPaused = false
            scene.setMotionEnabled(motionDesired)
        } else {
            scene.isPaused = true
            scene.setMotionEnabled(false)
        }
    }

    private func rebuild() {
        guard let provider = cellProvider else { return }
        let balls: [IGravityBall] = items.compactMap { item in
            let view = provider(item)
            guard let cg = BallSnapshot.cgImage(from: view) else {
                assertionFailure("IGravity: 无法快照 cell（尺寸为 0 或渲染失败）")
                return nil
            }
            let diameter = min(view.bounds.width, view.bounds.height) > 0
                ? min(view.bounds.width, view.bounds.height)
                : min(view.intrinsicContentSize.width, view.intrinsicContentSize.height)
            return IGravityBall(token: AnyHashable(item), cgImage: cg, diameter: diameter) { [weak self] in
                self?.onSelect?(item)
            }
        }
        scene.applyBalls(balls)
    }

    @objc private func handleTapGesture(_ gr: UITapGestureRecognizer) {
        selectItem(at: gr.location(in: self))
    }

    // MARK: Testing hooks

    var sceneForTesting: IGravityScene { scene }

    /// 把视图坐标换算到场景坐标并命中（等价 tap 路径）。
    func selectItem(at point: CGPoint) {
        guard skView.scene != nil else { return }
        let scenePoint = skView.convert(point, to: scene)
        scene.handleTap(atScenePoint: scenePoint)
    }
}
