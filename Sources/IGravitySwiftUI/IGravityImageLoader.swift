//
//  IGravityImageLoader.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import SDWebImage

/// A cancellable asynchronous image-loading operation.
protocol IGravityImageLoadOperation: AnyObject {
    /// Cancels the underlying image request.
    func cancel()
}

/// A main-actor image loader used by URL-backed SwiftUI gravity balls.
@MainActor
protocol IGravityImageLoading: AnyObject {
    /// Starts loading an image from a URL.
    ///
    /// - Parameters:
    ///   - url: The remote image location.
    ///   - completion: A closure invoked with the loaded image, or `nil` when loading fails.
    /// - Returns: A cancellable operation, or `nil` when no operation was created.
    @discardableResult
    func loadImage(with url: URL, completion: @escaping (UIImage?) -> Void) -> IGravityImageLoadOperation?
}

/// A type-erased cancellable wrapper around an SDWebImage operation.
private final class SDWebImageLoadOperation: IGravityImageLoadOperation {
    /// The underlying SDWebImage operation, when one was created.
    private let operation: SDWebImageOperation?

    /// Creates a wrapper for an optional SDWebImage operation.
    ///
    /// - Parameter operation: The operation to cancel through this wrapper.
    init(operation: SDWebImageOperation?) {
        self.operation = operation
    }

    /// Cancels the wrapped SDWebImage operation.
    func cancel() {
        operation?.cancel()
    }
}

/// The shared SDWebImage-backed loader used by SwiftUI URL image balls.
@MainActor
final class SDWebImageGravityImageLoader: IGravityImageLoading {
    /// The process-wide loader instance.
    static let shared = SDWebImageGravityImageLoader()

    /// Prevents callers from creating additional shared-loader instances.
    private init() {}

    /// Loads an image with SDWebImage and delivers its final result on the main queue.
    ///
    /// - Parameters:
    ///   - url: The remote image location.
    ///   - completion: A closure invoked with the final image, or `nil` on failure.
    /// - Returns: A cancellable wrapper around the SDWebImage request.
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

/// Rasterization helpers for remote images and solid-color placeholders.
enum IGravityImageTextureRenderer {
    /// Renders an image into a square, aspect-filled gravity-ball texture.
    ///
    /// - Parameters:
    ///   - image: The image to aspect-fill into the output bounds.
    ///   - diameter: The output width and height, in points.
    /// - Returns: The rendered image, or `nil` when rendering cannot produce a `CGImage`.
    static func cgImage(from image: UIImage, diameter: CGFloat) -> CGImage? {
        render(diameter: diameter) { rect in
            image.draw(in: aspectFillRect(for: image.size, in: rect))
        }
    }

    /// Renders a square solid-color placeholder texture.
    ///
    /// - Parameters:
    ///   - diameter: The output width and height, in points.
    ///   - color: The platform-independent placeholder color.
    /// - Returns: The rendered placeholder, or `nil` for a nonpositive diameter.
    static func placeholder(diameter: CGFloat, color: IGravityRGBA) -> CGImage? {
        render(diameter: diameter) { rect in
            UIColor(red: CGFloat(color.r),
                    green: CGFloat(color.g),
                    blue: CGFloat(color.b),
                    alpha: CGFloat(color.a)).setFill()
            UIRectFill(rect)
        }
    }

    /// Creates a transparent square image and executes a drawing closure inside its bounds.
    ///
    /// - Parameters:
    ///   - diameter: The output width and height, in points.
    ///   - draw: A closure that draws into the complete output rectangle.
    /// - Returns: The rendered image, or `nil` for a nonpositive diameter or failed conversion.
    private static func render(diameter: CGFloat, draw: (CGRect) -> Void) -> CGImage? {
        guard diameter > 0 else { return nil }
        let size = CGSize(width: diameter, height: diameter)
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { _ in draw(CGRect(origin: .zero, size: size)) }.cgImage
    }

    /// Computes the centered rectangle that aspect-fills an image into destination bounds.
    ///
    /// - Parameters:
    ///   - imageSize: The source image dimensions.
    ///   - bounds: The destination rectangle to fill.
    /// - Returns: A centered rectangle that covers `bounds` while preserving aspect ratio.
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
