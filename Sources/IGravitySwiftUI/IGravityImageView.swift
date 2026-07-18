//
//  IGravityImageView.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import SwiftUI
import SpriteKit
import IGravityCore
import UIKit

/// A SwiftUI gravity view that asynchronously fills balls with remote images.
///
/// The view immediately creates each ball with a solid-color placeholder, uses SDWebImage to load
/// its URL, and refreshes only the matching retained node when the request finishes.
public struct IGravityImageView<Item: Hashable>: View {

    /// The ordered, hashable models currently represented by image balls.
    private let items: [Item]

    /// The immutable settings used to create the view's long-lived scene.
    private let configuration: IGravityConfiguration

    /// The optional imperative handle attached when the view becomes visible.
    private let controller: IGravityController?

    /// The optional action invoked with the selected item.
    private let onSelect: ((Item) -> Void)?

    /// The closure that resolves each model to an optional remote image URL.
    private let imageURL: (Item) -> URL?

    /// The common diameter of all image balls, in points.
    private let diameter: CGFloat

    /// The color rendered before an image loads or when a model has no URL.
    private let placeholderColor: IGravityRGBA

    /// The state object that preserves the scene and image requests across SwiftUI reconstruction.
    @StateObject private var holder: ImageSceneHolder

    /// Creates a URL-backed gravity view using the package's shared SDWebImage loader.
    ///
    /// - Parameters:
    ///   - items: The ordered, hashable models represented by image balls.
    ///   - imageURL: A closure that returns the remote image URL for a model, or `nil` to keep its
    ///     placeholder.
    ///   - diameter: The diameter of every ball, in points.
    ///   - configuration: The physics, motion, boundary, and appearance settings.
    ///   - controller: An optional handle for imperative drop-in and motion commands.
    ///   - placeholderColor: The color shown until a remote image becomes available.
    ///   - onSelect: An optional action invoked with the model of the selected ball.
    public init(_ items: [Item],
                imageURL: @escaping (Item) -> URL?,
                diameter: CGFloat,
                configuration: IGravityConfiguration = .init(),
                controller: IGravityController? = nil,
                placeholderColor: IGravityRGBA = IGravityRGBA(r: 0.9, g: 0.9, b: 0.9, a: 1),
                onSelect: ((Item) -> Void)? = nil) {
        self.items = items
        self.configuration = configuration
        self.controller = controller
        self.onSelect = onSelect
        self.imageURL = imageURL
        self.diameter = diameter
        self.placeholderColor = placeholderColor
        _holder = StateObject(wrappedValue: ImageSceneHolder(configuration: configuration))
    }

    /// Creates a URL-backed gravity view with an injectable image loader.
    ///
    /// This initializer supports deterministic tests while preserving the public initializer's
    /// behavior.
    ///
    /// - Parameters:
    ///   - items: The ordered, hashable models represented by image balls.
    ///   - imageURL: A closure that resolves each model to an optional remote image URL.
    ///   - diameter: The diameter of every ball, in points.
    ///   - configuration: The physics, motion, boundary, and appearance settings.
    ///   - controller: An optional imperative command handle.
    ///   - placeholderColor: The color shown before or instead of a remote image.
    ///   - onSelect: An optional action invoked with the selected model.
    ///   - imageLoader: The loader used for remote image requests.
    init(_ items: [Item],
         imageURL: @escaping (Item) -> URL?,
         diameter: CGFloat,
         configuration: IGravityConfiguration = .init(),
         controller: IGravityController? = nil,
         placeholderColor: IGravityRGBA = IGravityRGBA(r: 0.9, g: 0.9, b: 0.9, a: 1),
         onSelect: ((Item) -> Void)? = nil,
         imageLoader: IGravityImageLoading) {
        self.items = items
        self.configuration = configuration
        self.controller = controller
        self.onSelect = onSelect
        self.imageURL = imageURL
        self.diameter = diameter
        self.placeholderColor = placeholderColor
        _holder = StateObject(wrappedValue: ImageSceneHolder(configuration: configuration, imageLoader: imageLoader))
    }

    /// The SpriteKit-backed image balls and their SwiftUI lifecycle integration.
    public var body: some View {
        GeometryReader { geo in
            SpriteView(scene: holder.scene(size: geo.size), options: [.allowsTransparency])
                .onAppear {
                    holder.setVisible(true)
                    controller.map { holder.bindController($0) }
                    holder.updateImageItems(items: items,
                                            imageURL: imageURL,
                                            diameter: diameter,
                                            placeholderColor: placeholderColor,
                                            onSelect: onSelect)
                    holder.scene(size: geo.size).setMotionEnabled(controller?.motionDesired ?? true)
                }
                .onDisappear {
                    holder.setVisible(false)
                    holder.scene(size: geo.size).setMotionEnabled(false)
                }
                .onChange(of: items) { _ in
                    holder.updateImageItems(items: items,
                                            imageURL: imageURL,
                                            diameter: diameter,
                                            placeholderColor: placeholderColor,
                                            onSelect: onSelect)
                }
                .contentShape(Rectangle())
                .onTapGesture { location in holder.handleTap(at: location) }
        }
    }
}

/// A main-actor owner that preserves an image scene and its request state across SwiftUI updates.
@MainActor
final class ImageSceneHolder: ObservableObject {
    /// The long-lived scene rendered by the SwiftUI `SpriteView`.
    let scene: IGravityScene

    /// The loader used to resolve remote image URLs.
    private let imageLoader: IGravityImageLoading

    /// The attached command controller, retained weakly to avoid an ownership cycle.
    private weak var controller: IGravityController?

    /// Whether the owning SwiftUI view is currently visible.
    private var isVisible = false

    /// The latest requested URL for each live model token.
    private var imageURLsByToken: [AnyHashable: URL] = [:]

    /// The URL whose image is currently installed for each token.
    private var loadedImageURLsByToken: [AnyHashable: URL] = [:]

    /// The in-flight image operation for each token.
    ///
    /// The unsafe nonisolated annotation permits cancellation during synchronous deinitialization;
    /// all normal mutation remains confined to the main actor.
    nonisolated(unsafe) private var imageOperationsByToken: [AnyHashable: IGravityImageLoadOperation] = [:]

    /// Creates a scene holder with an injectable image loader and activity observers.
    ///
    /// - Parameters:
    ///   - configuration: The settings used to construct the scene.
    ///   - imageLoader: The loader used for remote requests.
    init(configuration: IGravityConfiguration,
         imageLoader: IGravityImageLoading = SDWebImageGravityImageLoader.shared) {
        scene = IGravityScene(configuration: configuration)
        self.imageLoader = imageLoader
        NotificationCenter.default.addObserver(
            self, selector: #selector(appWillResignActive),
            name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(appDidBecomeActive),
            name: UIApplication.didBecomeActiveNotification, object: nil)
    }

    /// Cancels all requests and removes activity observers before releasing the holder.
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

    /// Resumes a visible scene and restores the attached controller's motion preference.
    @objc private func appDidBecomeActive() {
        guard isVisible else { return }
        scene.isPaused = false
        scene.setMotionEnabled(controller?.motionDesired ?? true)
    }

    /// Updates whether the owning SwiftUI view is visible.
    ///
    /// Hiding the view pauses the scene and cancels current requests. A later data update or
    /// appearance may start requests again for images that have not completed.
    ///
    /// - Parameter visible: Whether the scene is currently on screen.
    func setVisible(_ visible: Bool) {
        isVisible = visible
        scene.isPaused = !visible
        if !visible {
            cancelImageLoads()
        }
    }

    /// Resizes and returns the long-lived image scene.
    ///
    /// - Parameter size: The latest positive size proposed by SwiftUI.
    /// - Returns: The holder's gravity scene.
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
        let scenePoint = CGPoint(x: point.x, y: scene.size.height - point.y)
        scene.handleTap(atScenePoint: scenePoint)
    }

    /// Reconciles URL-backed models, placeholders, loaded textures, and in-flight requests.
    ///
    /// Removed tokens cancel their requests and clear bookkeeping. A changed URL restores the
    /// placeholder and invalidates the old result. Completion handlers verify the token's latest
    /// URL before refreshing its retained scene node, preventing stale requests from replacing a
    /// newer image.
    ///
    /// - Parameters:
    ///   - items: The ordered, hashable models to represent.
    ///   - imageURL: A closure that resolves each model to an optional remote URL.
    ///   - diameter: The common ball diameter, in points.
    ///   - placeholderColor: The color rendered before or instead of a remote image.
    ///   - onSelect: The optional action invoked with the selected model.
    func updateImageItems<Item: Hashable>(items: [Item],
                                          imageURL: (Item) -> URL?,
                                          diameter: CGFloat,
                                          placeholderColor: IGravityRGBA,
                                          onSelect: ((Item) -> Void)?) {
        let placeholder = IGravityImageTextureRenderer.placeholder(diameter: diameter, color: placeholderColor)
        let balls: [IGravityBall] = items.compactMap { item in
            guard let cgImage = placeholder else { return nil }
            return IGravityBall(token: AnyHashable(item), cgImage: cgImage, diameter: diameter) {
                onSelect?(item)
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

    /// Cancels and forgets every in-flight image request.
    private func cancelImageLoads() {
        imageOperationsByToken.values.forEach { $0.cancel() }
        imageOperationsByToken.removeAll()
    }
}
