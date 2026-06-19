//
//  SwiftUIBallSnapshot.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import SwiftUI

/// 用 ImageRenderer（iOS 16+）把任意 SwiftUI View 快照成 CGImage。
enum SwiftUIBallSnapshot {
    @MainActor
    static func cgImage<V: View>(from view: V, scale: CGFloat) -> CGImage? {
        // 方形快照即可：圆形轮廓由 IGravityBallNode 的矢量圆负责，纹理只填充内部（与 UIKit 端一致）。
        let renderer = ImageRenderer(content: view)
        renderer.scale = scale
        return renderer.cgImage
    }
}
