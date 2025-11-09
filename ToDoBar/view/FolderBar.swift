//
//  FolderBar.swift
//  ToDoBar
//
//  顶部文件夹横向选择栏
//

import SwiftUI

struct FolderBar: View {
  @Binding var folders: [String]
  @Binding var currentFolder: String?
  var onAddFolder: () -> Void

  var body: some View {
    HStack(spacing: 8) {
      if folders.isEmpty {
        Button(action: onAddFolder) {
          Label("添加文件夹", systemImage: "folder.badge.plus")
            .labelStyle(.titleAndIcon)
            .font(.callout)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .overlay(
              RoundedRectangle(cornerRadius: 8)
                .stroke(style: StrokeStyle(lineWidth: 1, dash: [4]))
                .foregroundColor(.secondary)
            )
        }
        .buttonStyle(.plain)
      } else {
        // 纯滚动容器：不再进行任何自动滚动/居中
        ScrollView(.horizontal, showsIndicators: false) {
          HStack(spacing: 8) {
            ForEach(folders, id: \.self) { path in
              let name = URL(fileURLWithPath: path).lastPathComponent
              let selected = currentFolder == path
              Button(action: { currentFolder = path }) {
                HStack(spacing: 6) {
                  Text(name)
                    .font(.callout)
                    .lineLimit(1)
                    .truncationMode(.tail)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                  Group {
                    if selected { Color.accentColor }
                    else { Color.gray.opacity(0.12) }
                  }
                )
                .foregroundColor(selected ? .white : .primary)
                .overlay(
                  RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.gray.opacity(0.25), lineWidth: 1)
                )
                .cornerRadius(8)
              }
              .buttonStyle(.plain)
              .contentShape(Rectangle())
              .help(name)
            }
          }
          .padding(.vertical, 2)
        }
      }

      Spacer(minLength: 0)
    }
  }
}
