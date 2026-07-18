//
//  IGravityRGBA.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

/// A platform-independent red, green, blue, and alpha color value.
///
/// Components conventionally use the closed range `0...1`. The SwiftUI and UIKit targets provide
/// conversions to their native color types.
public struct IGravityRGBA: Equatable, Sendable {
    /// The red component.
    public var r: Double

    /// The green component.
    public var g: Double

    /// The blue component.
    public var b: Double

    /// The alpha component.
    public var a: Double

    /// Creates a platform-independent color from RGBA components.
    ///
    /// - Parameters:
    ///   - r: The red component, conventionally from `0` to `1`.
    ///   - g: The green component, conventionally from `0` to `1`.
    ///   - b: The blue component, conventionally from `0` to `1`.
    ///   - a: The alpha component, conventionally from `0` to `1`.
    public init(r: Double, g: Double, b: Double, a: Double = 1) {
        self.r = r; self.g = g; self.b = b; self.a = a
    }

    /// A fully transparent black color used by the default scene background.
    public static let clear = IGravityRGBA(r: 0, g: 0, b: 0, a: 0)
}
