//
//  IGravityRGBA+UIColor.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import IGravityCore

/// UIKit color conversion for the platform-independent gravity color value.
public extension IGravityRGBA {
    /// The equivalent UIKit color.
    var uiColor: UIColor {
        UIColor(red: CGFloat(r), green: CGFloat(g), blue: CGFloat(b), alpha: CGFloat(a))
    }
}
