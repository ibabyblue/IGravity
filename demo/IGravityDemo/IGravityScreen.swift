//
//  IGravityScreen.swift
//  IGravityDemo
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import SwiftUI
import IGravitySwiftUI

/// SwiftUI 演示页：20 个彩色圆形球掉落堆叠，底部按钮触发重新掉落动画。
struct IGravityScreen: View {

    @StateObject private var controller = IGravityController()
    @State private var selectedID: Int?

    var body: some View {
        // 用 ZStack 让球墙铺满整屏（球能落到屏幕底部），按钮浮在底部——与 UIKit 页一致。
        ZStack(alignment: .bottom) {
            // 球墙主体：cell 给纯方形即可——组件用矢量圆裁成球（与 UIKit 端一致）。
            IGravityView(Array(0..<20), controller: controller, onSelect: { selectedID = $0 }) { id in
                Rectangle()
                    .fill(Color(hue: Double(id) / 20, saturation: 0.7, brightness: 0.9))
                    .frame(width: 56, height: 56)
            }
            .ignoresSafeArea()   // 铺满整屏，球落到屏幕最底（与 UIKit 的 view.bounds 一致）

            // 命令式触发重新掉落：白色胶囊浮层，避免与底部球堆混在一起（与 UIKit 页一致）。
            Button("重新掉落") { controller.dropIn() }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Color(.systemBackground), in: Capsule())
                .shadow(color: .black.opacity(0.15), radius: 6, y: 2)
                .padding(.bottom, 16)
        }
        .alert(selectedID.map { "选中 \($0)" } ?? "选中",
               isPresented: selectedIDAlertPresented) {
            Button("OK", role: .cancel) {}
        }
    }

    private var selectedIDAlertPresented: Binding<Bool> {
        Binding(
            get: { selectedID != nil },
            set: { if !$0 { selectedID = nil } }
        )
    }
}

/// SwiftUI 图片演示页：传入 URL，IGravityImageView 内部用 SDWebImage 异步加载并刷新对应球纹理。
struct IGravityImageScreen: View {

    @StateObject private var controller = IGravityController()
    @State private var selectedItem: DemoImageItem?
    private let items = DemoImageItem.samples

    var body: some View {
        ZStack(alignment: .bottom) {
            IGravityImageView(
                items,
                imageURL: { $0.url },
                diameter: 64,
                controller: controller,
                placeholderColor: IGravityRGBA(r: 0.88, g: 0.88, b: 0.88),
                onSelect: { selectedItem = $0 }
            )
            .ignoresSafeArea()

            Button("重新掉落") { controller.dropIn() }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Color(.systemBackground), in: Capsule())
                .shadow(color: .black.opacity(0.15), radius: 6, y: 2)
                .padding(.bottom, 16)
        }
        .alert(selectedItem.map { "选中图片 \($0.id)" } ?? "选中图片",
               isPresented: selectedItemAlertPresented) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(selectedItem?.url.absoluteString ?? "")
        }
    }

    private var selectedItemAlertPresented: Binding<Bool> {
        Binding(
            get: { selectedItem != nil },
            set: { if !$0 { selectedItem = nil } }
        )
    }
}
