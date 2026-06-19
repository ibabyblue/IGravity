//
//  IGravityRGBA+Color.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import SwiftUI
import IGravityCore

public extension IGravityRGBA {
    /// 转 SwiftUI 颜色。
    var color: Color {
        Color(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}
