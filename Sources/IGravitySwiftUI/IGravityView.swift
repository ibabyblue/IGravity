//
//  IGravityView.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import SwiftUI
import SpriteKit
import IGravityCore
import UIKit

/// 重力物理球墙（SwiftUI）：声明式数据驱动，倾斜随重力滚动，点击回调。
///
/// ```swift
/// IGravityView(sneakers, onSelect: { router.push($0) }) { BallCell($0) }
///     .frame(height: 120)
/// ```
public struct IGravityView<Item: Hashable, Cell: View>: View {

    private let items: [Item]
    private let configuration: IGravityConfiguration
    private let controller: IGravityController?
    private let onSelect: ((Item) -> Void)?
    private let cell: (Item) -> Cell

    @StateObject private var holder: SceneHolder

    public init(_ items: [Item],
                configuration: IGravityConfiguration = .init(),
                controller: IGravityController? = nil,
                onSelect: ((Item) -> Void)? = nil,
                @ViewBuilder cell: @escaping (Item) -> Cell) {
        self.items = items
        self.configuration = configuration
        self.controller = controller
        self.onSelect = onSelect
        self.cell = cell
        _holder = StateObject(wrappedValue: SceneHolder(configuration: configuration))
    }

    public var body: some View {
        GeometryReader { geo in
            SpriteView(scene: holder.scene(size: geo.size), options: [.allowsTransparency])
                .onAppear {
                    controller.map { holder.bindController($0) }
                    holder.update(items: items, cell: cell, onSelect: onSelect)
                    holder.scene(size: geo.size).setMotionEnabled(controller?.motionDesired ?? true)
                }
                .onDisappear { holder.scene(size: geo.size).setMotionEnabled(false) }
                .onChange(of: items) { _ in
                    holder.update(items: items, cell: cell, onSelect: onSelect)
                }
                .contentShape(Rectangle())
                .onTapGesture { location in holder.handleTap(at: location) }
        }
    }
}

/// 持有长生命周期的 scene，避免 SwiftUI 重绘重建物理世界。
@MainActor
final class SceneHolder: ObservableObject {
    let scene: IGravityScene
    private weak var controller: IGravityController?

    init(configuration: IGravityConfiguration) {
        scene = IGravityScene(configuration: configuration)
        // 用 NotificationCenter 监听 active 状态（scenePhase 在 UIHostingController 宿主环境下不可靠）：
        // inactive（含下拉控制中心/通知中心）时暂停渲染，恢复时重置节拍，避免持续掉帧。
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
        scene.isPaused = false
        scene.setMotionEnabled(controller?.motionDesired ?? true)
    }

    func scene(size: CGSize) -> IGravityScene {
        if size.width > 0, size.height > 0 { scene.size = size }
        return scene
    }

    func bindController(_ controller: IGravityController) {
        self.controller = controller
        controller.attach(scene)
    }

    func handleTap(at point: CGPoint) {
        // SwiftUI 左上原点 → SpriteKit 左下原点：翻 y。
        // 依赖 scene 的 .resizeFill：场景尺寸恒等于视图尺寸，故可直接翻转 y。
        let scenePoint = CGPoint(x: point.x, y: scene.size.height - point.y)
        scene.handleTap(atScenePoint: scenePoint)
    }

    func update<Item: Hashable, Cell: View>(items: [Item],
                                            cell: (Item) -> Cell,
                                            onSelect: ((Item) -> Void)?) {
        let scale = scene.view?.window?.screen.scale ?? UIScreen.main.scale
        let balls: [IGravityBall] = items.compactMap { item in
            guard let cg = SwiftUIBallSnapshot.cgImage(from: cell(item), scale: scale) else {
                assertionFailure("IGravity: 无法快照 SwiftUI cell")
                return nil
            }
            let diameter = CGFloat(cg.width) / scale
            return IGravityBall(token: AnyHashable(item), cgImage: cg, diameter: diameter) {
                onSelect?(item)
            }
        }
        scene.applyBalls(balls)
    }
}
