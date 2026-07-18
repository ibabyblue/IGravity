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

/// A UIKit view that renders custom or remote-image content as gravity-driven balls.
///
/// Use ``setItems(_:cellProvider:)`` to snapshot caller-provided views, or
/// ``setImageItems(_:imageURL:diameter:placeholderColor:)`` to let the package load remote images.
/// Stable item identity preserves matching SpriteKit nodes across incremental updates.
///
/// ```swift
/// let view = IGravityView<Sneaker>()
/// view.onSelect = { router.push($0) }
/// view.setItems(sneakers) { BallCell($0) }
/// ```
public final class IGravityView<Item: Hashable>: UIView {

    /// The action invoked with the model represented by a selected ball.
    public var onSelect: ((Item) -> Void)?

    /// The immutable settings used to create the gravity scene.
    private let configuration: IGravityConfiguration

    /// The transparent SpriteKit view embedded edge-to-edge in this view.
    private let skView = SKView()

    /// The long-lived gravity scene presented by the SpriteKit view.
    private let scene: IGravityScene

    /// The loader used for URL-backed image balls.
    private let imageLoader: IGravityImageLoading

    /// The ordered models supplied by the most recent item update.
    private var items: [Item] = []

    /// The custom-view provider used by ``reloadData()``, or `nil` in URL image mode.
    private var cellProvider: ((Item) -> UIView)?

    /// Whether device-driven gravity should run while the view is in a window.
    private var motionDesired = true

    /// The latest requested URL for each live model token.
    private var imageURLsByToken: [AnyHashable: URL] = [:]

    /// The URL whose image is currently installed for each token.
    private var loadedImageURLsByToken: [AnyHashable: URL] = [:]

    /// The in-flight image operation for each token.
    ///
    /// The unsafe nonisolated annotation permits cancellation during synchronous deinitialization;
    /// all normal mutation remains confined to the main actor.
    nonisolated(unsafe) private var imageOperationsByToken: [AnyHashable: IGravityImageLoadOperation] = [:]

    /// Creates an empty gravity view using the shared SDWebImage loader.
    ///
    /// - Parameter configuration: The physics, motion, boundary, and appearance settings.
    public init(configuration: IGravityConfiguration = .init()) {
        self.configuration = configuration
        self.scene = IGravityScene(configuration: configuration)
        self.imageLoader = SDWebImageGravityImageLoader.shared
        super.init(frame: .zero)
        commonInit()
    }

    /// Creates an empty gravity view with an injectable image loader.
    ///
    /// This initializer supports deterministic tests while preserving the public initializer's
    /// behavior.
    ///
    /// - Parameters:
    ///   - configuration: The physics, motion, boundary, and appearance settings.
    ///   - imageLoader: The loader used for URL-backed image requests.
    init(configuration: IGravityConfiguration = .init(), imageLoader: IGravityImageLoading) {
        self.configuration = configuration
        self.scene = IGravityScene(configuration: configuration)
        self.imageLoader = imageLoader
        super.init(frame: .zero)
        commonInit()
    }

    /// Storyboard and archive construction are unavailable because the view requires typed items.
    ///
    /// - Parameter coder: The decoder supplied by UIKit.
    @available(*, unavailable)
    public required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Configures the embedded SpriteKit view, tap recognition, constraints, and activity observers.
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

    /// Cancels all requests and removes activity observers before releasing the view.
    deinit {
        imageOperationsByToken.values.forEach { $0.cancel() }
        imageOperationsByToken.removeAll()
        NotificationCenter.default.removeObserver(self)
    }

    /// Pauses rendering and motion sampling before the application becomes inactive.
    @objc private func appWillResignActive() {
        scene.isPaused = true
        scene.setMotionEnabled(false)
    }

    /// Resumes an attached scene and restores the caller's motion preference.
    @objc private func appDidBecomeActive() {
        guard window != nil else { return }
        scene.isPaused = false
        scene.setMotionEnabled(motionDesired)
    }

    /// Replaces the current data with custom UIKit views rendered as ball textures.
    ///
    /// Switching to custom-view mode cancels all image requests and clears URL bookkeeping before
    /// snapshotting the supplied items.
    ///
    /// - Parameters:
    ///   - items: The ordered, hashable models to represent.
    ///   - cellProvider: A closure that creates the UIKit content for each model.
    public func setItems(_ items: [Item], cellProvider: @escaping (Item) -> UIView) {
        cancelImageLoads()
        imageURLsByToken.removeAll()
        loadedImageURLsByToken.removeAll()
        self.items = items
        self.cellProvider = cellProvider
        rebuild()
    }

    /// Replaces the current data with fixed-diameter balls backed by remote images.
    ///
    /// Each ball appears immediately with the placeholder color. Removed tokens cancel their
    /// requests, changed URLs invalidate older results, and a completion updates only the token
    /// whose latest requested URL still matches, preventing stale-image replacement.
    ///
    /// - Parameters:
    ///   - items: The ordered, hashable models to represent.
    ///   - imageURL: A closure that returns a remote image URL, or `nil` to retain the placeholder.
    ///   - diameter: The diameter of every image ball, in points.
    ///   - placeholderColor: The color shown before or instead of a loaded image.
    public func setImageItems(_ items: [Item],
                              imageURL: @escaping (Item) -> URL?,
                              diameter: CGFloat,
                              placeholderColor: UIColor = UIColor(white: 0.9, alpha: 1)) {
        self.items = items
        cellProvider = nil

        let placeholder = IGravityImageTextureRenderer.placeholder(diameter: diameter, color: placeholderColor)
        let balls: [IGravityBall] = items.compactMap { item in
            guard let cgImage = placeholder else { return nil }
            return IGravityBall(token: AnyHashable(item), cgImage: cgImage, diameter: diameter) { [weak self] in
                self?.onSelect?(item)
            }
        }

        let currentTokens = Set(balls.map(\.token))
        for token in Array(imageOperationsByToken.keys) where !currentTokens.contains(token) {
            imageOperationsByToken[token]?.cancel()
            imageOperationsByToken[token] = nil
            imageURLsByToken[token] = nil
            loadedImageURLsByToken[token] = nil
        }

        scene.applyBalls(balls, refreshKeptContent: false)

        var seenImageTokens = Set<AnyHashable>()
        for item in items {
            let token = AnyHashable(item)
            guard seenImageTokens.insert(token).inserted else { continue }
            guard let url = imageURL(item) else {
                imageOperationsByToken[token]?.cancel()
                imageOperationsByToken[token] = nil
                imageURLsByToken[token] = nil
                loadedImageURLsByToken[token] = nil
                if let placeholder {
                    scene.updateBall(token: token, cgImage: placeholder, diameter: diameter)
                }
                continue
            }

            let previousURL = imageURLsByToken[token]
            if previousURL != url {
                imageOperationsByToken[token]?.cancel()
                imageOperationsByToken[token] = nil
                imageURLsByToken[token] = url
                loadedImageURLsByToken[token] = nil
                if let placeholder {
                    scene.updateBall(token: token, cgImage: placeholder, diameter: diameter)
                }
            }

            guard loadedImageURLsByToken[token] != url, imageOperationsByToken[token] == nil else { continue }
            imageOperationsByToken[token] = imageLoader.loadImage(with: url) { [weak self] image in
                guard let self, self.imageURLsByToken[token] == url else { return }
                self.imageOperationsByToken[token] = nil
                guard let image,
                      let cgImage = IGravityImageTextureRenderer.cgImage(from: image, diameter: diameter) else {
                    return
                }
                self.loadedImageURLsByToken[token] = url
                self.scene.updateBall(token: token, cgImage: cgImage, diameter: diameter)
            }
        }
    }

    /// Rebuilds custom-view balls from the latest items and cell provider.
    ///
    /// This method has no effect while the view is configured for URL image mode.
    public func reloadData() { rebuild() }

    /// Records an enabled motion preference and starts device-driven gravity when available.
    public func startMotion() { motionDesired = true; scene.setMotionEnabled(true) }

    /// Records a disabled motion preference and restores downward scene gravity.
    public func stopMotion() { motionDesired = false; scene.setMotionEnabled(false) }

    /// Replays the scene's top-edge drop-in motion.
    public func dropIn() { scene.dropIn() }

    /// Keeps the scene sized to the view and presents it after the first positive-area layout.
    ///
    /// The first presentation replays drop-in when balls were configured before layout completed.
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

    /// Starts or pauses scene simulation as the view enters or leaves a window.
    ///
    /// Reattachment restores the caller's recorded motion preference.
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

    /// Snapshots the latest custom views and reconciles them with the scene.
    ///
    /// Models whose providers produce a zero-sized or unrenderable view are omitted after an
    /// assertion in debug builds.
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

    /// Cancels and forgets every in-flight image request.
    private func cancelImageLoads() {
        imageOperationsByToken.values.forEach { $0.cancel() }
        imageOperationsByToken.removeAll()
    }

    /// Converts a tap gesture location into a testable selection request.
    ///
    /// - Parameter gr: The tap recognizer attached to this gravity view.
    @objc private func handleTapGesture(_ gr: UITapGestureRecognizer) {
        selectItem(at: gr.location(in: self))
    }

    // MARK: Testing hooks

    /// The long-lived gravity scene exposed to the package's test target.
    var sceneForTesting: IGravityScene { scene }

    /// Converts a view-space point into scene coordinates and performs ball hit testing.
    ///
    /// This method follows the same path as the tap recognizer and has no effect before the scene
    /// is presented.
    ///
    /// - Parameter point: The location in this view's coordinate system.
    func selectItem(at point: CGPoint) {
        guard skView.scene != nil else { return }
        let scenePoint = skView.convert(point, to: scene)
        scene.handleTap(atScenePoint: scenePoint)
    }
}
