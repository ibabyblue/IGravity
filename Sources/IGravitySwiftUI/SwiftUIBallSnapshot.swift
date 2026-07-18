//
//  SwiftUIBallSnapshot.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import SwiftUI

/// Rasterization helpers that snapshot arbitrary SwiftUI content into gravity-ball textures.
enum SwiftUIBallSnapshot {
    /// Renders a SwiftUI view into a Core Graphics image at the supplied display scale.
    ///
    /// The output remains square only when the source view's proposed size is square. The ball's
    /// circular outline is supplied later by ``IGravityBallNode`` rather than by this snapshot.
    ///
    /// - Parameters:
    ///   - view: The SwiftUI content to render.
    ///   - scale: The number of output pixels per point.
    /// - Returns: The rendered image, or `nil` when `ImageRenderer` cannot produce one.
    @MainActor
    static func cgImage<V: View>(from view: V, scale: CGFloat) -> CGImage? {
        // 方形快照即可：圆形轮廓由 IGravityBallNode 的矢量圆负责，纹理只填充内部（与 UIKit 端一致）。
        let renderer = ImageRenderer(content: view)
        renderer.scale = scale
        return renderer.cgImage
    }
}
