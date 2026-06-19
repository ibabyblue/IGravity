//
//  BallSnapshot.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit

/// 把使用方提供的 UIView 快照成 CGImage，作为球纹理。
enum BallSnapshot {
    @MainActor
    static func cgImage(from view: UIView) -> CGImage? {
        var size = view.bounds.size
        if size.width <= 0 || size.height <= 0 {
            size = view.intrinsicContentSize
        }
        guard size.width > 0, size.height > 0 else { return nil }
        view.bounds = CGRect(origin: .zero, size: size)
        view.layoutIfNeeded()
        // 方形快照即可：圆形轮廓由 IGravityBallNode 的矢量圆负责，纹理只负责填充内部。
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let image = renderer.image { ctx in view.layer.render(in: ctx.cgContext) }
        return image.cgImage
    }
}
