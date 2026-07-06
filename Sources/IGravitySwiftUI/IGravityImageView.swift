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

/// URL 图片重力球墙（SwiftUI）：传入图片 URL，组件用 SDWebImage 异步加载并自动刷新对应球纹理。
public struct IGravityImageView<Item: Hashable>: View {

    private let items: [Item]
    private let configuration: IGravityConfiguration
    private let controller: IGravityController?
    private let onSelect: ((Item) -> Void)?
    private let imageURL: (Item) -> URL?
    private let diameter: CGFloat
    private let placeholderColor: IGravityRGBA

    @StateObject private var holder: ImageSceneHolder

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

@MainActor
final class ImageSceneHolder: ObservableObject {
    let scene: IGravityScene
    private let imageLoader: IGravityImageLoading
    private weak var controller: IGravityController?
    private var isVisible = false
    private var imageURLsByToken: [AnyHashable: URL] = [:]
    private var loadedImageURLsByToken: [AnyHashable: URL] = [:]
    nonisolated(unsafe) private var imageOperationsByToken: [AnyHashable: IGravityImageLoadOperation] = [:]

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

    deinit {
        imageOperationsByToken.values.forEach { $0.cancel() }
        imageOperationsByToken.removeAll()
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func appWillResignActive() {
        scene.isPaused = true
        scene.setMotionEnabled(false)
    }

    @objc private func appDidBecomeActive() {
        guard isVisible else { return }
        scene.isPaused = false
        scene.setMotionEnabled(controller?.motionDesired ?? true)
    }

    func setVisible(_ visible: Bool) {
        isVisible = visible
        scene.isPaused = !visible
        if !visible {
            cancelImageLoads()
        }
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
        let scenePoint = CGPoint(x: point.x, y: scene.size.height - point.y)
        scene.handleTap(atScenePoint: scenePoint)
    }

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

    private func cancelImageLoads() {
        imageOperationsByToken.values.forEach { $0.cancel() }
        imageOperationsByToken.removeAll()
    }
}
