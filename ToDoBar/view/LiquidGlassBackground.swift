//
//  LiquidGlassBackground.swift
//  ToDoBar
//  使用系统菜单背景材质，移除额外叠加效果。

import SwiftUI

struct LiquidGlassBackground: View {
    var body: some View {
        // 使用系统菜单列表的原生背景
        VisualEffectView(material: .menu, blendingMode: .behindWindow)
    }
}
