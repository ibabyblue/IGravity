//
//  IGravityRGBA+Color.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import SwiftUI
import IGravityCore

/// SwiftUI color conversion for the platform-independent gravity color value.
public extension IGravityRGBA {
    /// The equivalent SwiftUI color in the sRGB color space.
    var color: Color {
        Color(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}
