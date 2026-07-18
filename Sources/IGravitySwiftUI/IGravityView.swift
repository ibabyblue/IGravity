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

/// A SwiftUI view that renders custom item content as gravity-driven, selectable balls.
///
/// Item identity drives incremental scene updates. Each custom SwiftUI cell is snapshotted into a
/// texture, while SpriteKit supplies collision physics and optional device-driven gravity.
///
/// ```swift
/// IGravityView(sneakers, onSelect: { router.push($0) }) { BallCell($0) }
///     .frame(height: 120)
/// ```
public struct IGravityView<Item: Hashable, Cell: View>: View {

    /// The ordered, hashable models currently represented by gravity balls.
    private let items: [Item]

    /// The immutable settings used to create the view's long-lived scene.
    private let configuration: IGravityConfiguration

    /// The optional imperative handle attached when the view becomes visible.
    private let controller: IGravityController?

    /// The optional action invoked with the selected item.
    private let onSelect: ((Item) -> Void)?

    /// The builder whose SwiftUI output is snapshotted for each item's texture.
    private let cell: (Item) -> Cell

    /// The state object that preserves the SpriteKit scene across SwiftUI view reconstruction.
    @StateObject private var holder: SceneHolder

    /// Creates a gravity-driven view with custom SwiftUI content for each item.
    ///
    /// - Parameters:
    ///   - items: The ordered, hashable models represented by gravity balls.
    ///   - configuration: The physics, motion, boundary, and appearance settings.
    ///   - controller: An optional handle for imperative drop-in and motion commands.
    ///   - onSelect: An optional action invoked with the model of the selected ball.
    ///   - cell: A view builder whose rendered size determines each ball's diameter and whose
    ///     pixels supply its texture.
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

    /// The SpriteKit-backed gravity content and its SwiftUI lifecycle integration.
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

/// A main-actor owner that preserves one SpriteKit scene across SwiftUI rendering updates.
@MainActor
final class SceneHolder: ObservableObject {
    /// The long-lived scene rendered by the SwiftUI `SpriteView`.
    let scene: IGravityScene

    /// The attached command controller, retained weakly to avoid an ownership cycle.
    private weak var controller: IGravityController?

    /// Creates a scene holder and registers application activity observers.
    ///
    /// - Parameter configuration: The settings used to construct the scene.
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

    /// Removes all application activity observers before releasing the holder.
    deinit { NotificationCenter.default.removeObserver(self) }

    /// Pauses rendering and motion sampling before the application becomes inactive.
    @objc private func appWillResignActive() {
        scene.isPaused = true
        scene.setMotionEnabled(false)
    }

    /// Resumes rendering and restores the attached controller's motion preference.
    @objc private func appDidBecomeActive() {
        scene.isPaused = false
        scene.setMotionEnabled(controller?.motionDesired ?? true)
    }

    /// Resizes and returns the long-lived scene.
    ///
    /// Zero-area proposals leave the previous valid scene size unchanged.
    ///
    /// - Parameter size: The latest size proposed by SwiftUI.
    /// - Returns: The holder's long-lived gravity scene.
    func scene(size: CGSize) -> IGravityScene {
        if size.width > 0, size.height > 0 { scene.size = size }
        return scene
    }

    /// Connects an imperative controller to the holder's scene.
    ///
    /// - Parameter controller: The controller that should forward commands to this scene.
    func bindController(_ controller: IGravityController) {
        self.controller = controller
        controller.attach(scene)
    }

    /// Converts a SwiftUI tap location into scene coordinates and performs hit testing.
    ///
    /// - Parameter point: A point in SwiftUI's upper-left-origin coordinate space.
    func handleTap(at point: CGPoint) {
        // SwiftUI 左上原点 → SpriteKit 左下原点：翻 y。
        // 依赖 scene 的 .resizeFill：场景尺寸恒等于视图尺寸，故可直接翻转 y。
        let scenePoint = CGPoint(x: point.x, y: scene.size.height - point.y)
        scene.handleTap(atScenePoint: scenePoint)
    }

    /// Snapshots a model collection into textured balls and reconciles them with the scene.
    ///
    /// Items that cannot produce a `CGImage` are omitted after triggering an assertion in debug
    /// builds. Each successful snapshot's pixel width and render scale determine its diameter.
    ///
    /// - Parameters:
    ///   - items: The ordered, hashable models to represent.
    ///   - cell: The SwiftUI content builder to snapshot for each model.
    ///   - onSelect: The optional action invoked with the selected model.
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
