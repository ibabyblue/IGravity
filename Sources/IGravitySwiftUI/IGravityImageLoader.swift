//
//  IGravityImageLoader.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import SDWebImage

protocol IGravityImageLoadOperation: AnyObject {
    func cancel()
}

@MainActor
protocol IGravityImageLoading: AnyObject {
    @discardableResult
    func loadImage(with url: URL, completion: @escaping (UIImage?) -> Void) -> IGravityImageLoadOperation?
}

private final class SDWebImageLoadOperation: IGravityImageLoadOperation {
    private let operation: SDWebImageOperation?

    init(operation: SDWebImageOperation?) {
        self.operation = operation
    }

    func cancel() {
        operation?.cancel()
    }
}

@MainActor
final class SDWebImageGravityImageLoader: IGravityImageLoading {
    static let shared = SDWebImageGravityImageLoader()

    private init() {}

    func loadImage(with url: URL, completion: @escaping (UIImage?) -> Void) -> IGravityImageLoadOperation? {
        let operation = SDWebImageManager.shared.loadImage(
            with: url,
            options: [],
            progress: nil
        ) { image, _, _, _, finished, _ in
            guard finished else { return }
            DispatchQueue.main.async {
                completion(image)
            }
        }
        return SDWebImageLoadOperation(operation: operation)
    }
}

enum IGravityImageTextureRenderer {
    static func cgImage(from image: UIImage, diameter: CGFloat) -> CGImage? {
        render(diameter: diameter) { rect in
            image.draw(in: aspectFillRect(for: image.size, in: rect))
        }
    }

    static func placeholder(diameter: CGFloat, color: IGravityRGBA) -> CGImage? {
        render(diameter: diameter) { rect in
            UIColor(red: CGFloat(color.r),
                    green: CGFloat(color.g),
                    blue: CGFloat(color.b),
                    alpha: CGFloat(color.a)).setFill()
            UIRectFill(rect)
        }
    }

    private static func render(diameter: CGFloat, draw: (CGRect) -> Void) -> CGImage? {
        guard diameter > 0 else { return nil }
        let size = CGSize(width: diameter, height: diameter)
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { _ in draw(CGRect(origin: .zero, size: size)) }.cgImage
    }

    private static func aspectFillRect(for imageSize: CGSize, in bounds: CGRect) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0 else { return bounds }
        let scale = max(bounds.width / imageSize.width, bounds.height / imageSize.height)
        let size = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
        return CGRect(x: bounds.midX - size.width / 2,
                      y: bounds.midY - size.height / 2,
                      width: size.width,
                      height: size.height)
    }
}
