//
//  MenuView.swift
//  ToDoBar
//
//  Created by Pavel Makhov on 2025-02-24.
//

import SwiftUI
import LaunchAtLogin

struct MenuView: View {
    @Binding var todos: [Todo]
    var onAddFolder: () -> Void
    
    var body: some View {
        Menu {
            // 顶部：添加文件夹
            Button("添加文件夹", action: onAddFolder)
            Divider()

            // 其他设置
            LaunchAtLogin.Toggle("登录时启动")
            Divider()

            // 退出
            Button(action: { NSApplication.shared.terminate(nil) }) {
                Label("退出", systemImage: "books.vertical")
            }
        } label: {
            Image(systemName: "chevron.down")
                .resizable()
                .scaledToFit()
                .frame(width: 16, height: 16)
                .padding(.vertical, 8)
                .padding(.leading, 10)
                .padding(.trailing, 6)
                .foregroundColor(.white)
                .background(Color.accentColor)
                .cornerRadius(8)
                .contentShape(Rectangle())
        }
        .labelsHidden()
        .menuStyle(BorderlessButtonMenuStyle())
        .menuIndicator(.hidden)
    }
}

//#Preview {
//    MenuView()
//}
