//
//  ContentView.swift
//  ToDoBar
//
//  Created by Pavel Makhov on 2022-08-24.
//

import SwiftUI
import Defaults
import LaunchAtLogin
import AppKit

struct ContentView: View {
    
    @Default(.todos) var todos
    @Default(.folders) var folders
    @Default(.currentFolder) var currentFolder
    
    // 移除对 NSApplicationDelegateAdaptor 的依赖，避免与 storyboard 中的 AppDelegate 冲突
    
    @State private var text: String = ""
    @State private var editedItem: String = ""
    
    @State private var newTodo: String = ""
    
    @State private var editedItemIdx: Int = -1
    @State private var hoverItemIdx: Int = -1
    @State private var hoverIdx: Int = -1
    
    @FocusState private var isTextFieldFocused: Bool
    @FocusState private var isTodoItemFocused: Bool
    
    var body: some View {
        VStack(spacing: 8) {
            // 顶部：文件夹横向选择栏（替换原 Picker）
            FolderBar(
                folders: $folders,
                currentFolder: $currentFolder,
                onAddFolder: addFoldersViaPanel
            )

            // 列表：仅显示未完成，按日期分组
            let filteredIndices = todos.indices.filter { i in
                let t = todos[i]
                return (currentFolder == nil || t.folder == currentFolder)
            }
            let groups = Dictionary(grouping: filteredIndices) { idx in
                todos[idx].date ?? "未分配日期"
            }
            let sortedDates = groups.keys.sorted(by: >)

            List {
                ForEach(sortedDates, id: \.self) { dateKey in
                    Section(header:
                                HStack {
                                    Text(dateKey)
                                    Spacer()
                                    if let d = Date.fromYMDString(dateKey) {
                                        Text(d.relativePastZHString())
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                    ) {
                        ForEach(groups[dateKey] ?? [], id: \.self) { index in
                            HStack {
                                TodoItemButton(isDone: $todos[index].isDone)
                                    .onChange(of: todos[index].isDone) { newVal in
                                        _ = MarkdownStore.mark(todo: todos[index], done: newVal)
                                    }

                                if editedItemIdx == index {
                                    EditableTodoItem(
                                        editedItem: $editedItem,
                                        isTodoItemFocused: $isTodoItemFocused,
                                        onSubmit: {
                                            // 回车时立即保存并结束编辑，避免视图切换导致失焦回调丢失
                                            let old = todos[index]
                                            _ = MarkdownStore.update(todo: old, newText: editedItem)
                                            todos[index] = Todo(text: editedItem, isDone: old.isDone, date: old.date, folder: old.folder)
                                            editedItemIdx = -1
                                            isTodoItemFocused = false
                                        },
                                        onExit: {
                                            // 退出命令时同样保存
                                            let old = todos[index]
                                            _ = MarkdownStore.update(todo: old, newText: editedItem)
                                            todos[index] = Todo(text: editedItem, isDone: old.isDone, date: old.date, folder: old.folder)
                                            editedItemIdx = -1
                                            isTodoItemFocused = false
                                        },
                                        onFocusChange: { isFocused in
                                            // 兜底：仅在仍处于该索引的编辑状态且失焦时保存一次
                                            if !isFocused, editedItemIdx == index {
                                                let old = todos[index]
                                                _ = MarkdownStore.update(todo: old, newText: editedItem)
                                                todos[index] = Todo(text: editedItem, isDone: old.isDone, date: old.date, folder: old.folder)
                                                editedItemIdx = -1
                                            }
                                        }
                                    )
                                } else {
                                    TodoItemView(
                                        text: todos[index].text,
                                        isDone: todos[index].isDone,
                                        onTap: {
                                            editedItemIdx = index
                                            editedItem = todos[index].text
                                            isTodoItemFocused = true
                                        },
                                        onHover: { isHovered in
                                            if isHovered {
                                                self.hoverIdx = index
                                            } else {
                                                self.hoverIdx = -1
                                            }
                                            DispatchQueue.main.async {
                                                if self.hoverIdx == index {
                                                    NSCursor.iBeam.push()
                                                } else {
                                                    NSCursor.pop()
                                                }
                                            }
                                        }
                                    )
                                    .transition(.opacity)
                                }

                                Spacer()
                                // 图标已移除：不再显示排序与删除按钮
                            }
                            .listRowSeparator(.hidden)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)

            // 新建输入区 + 菜单
            HStack {
                NewTodoField(
                    newTodo: $newTodo,
                    isTextFieldFocused: $isTextFieldFocused,
                    onAddTodo: {
                        guard !newTodo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
                        // 确保已选择文件夹
                        if currentFolder == nil {
                            addFoldersViaPanel()
                        }
                        guard let folderPath = currentFolder else { return }
                        let result = MarkdownStore.writeNewTodo(text: newTodo, toFolder: folderPath)
                        let dateStr = result?.date ?? MarkdownStore.todayString()
                        self.todos.append(Todo(text: newTodo, isDone: false, date: dateStr, folder: folderPath))
                        newTodo = ""
                    }
                )

                Spacer()

                MenuView(todos: $todos, onAddFolder: addFoldersViaPanel)
            }
        }
        .padding(8)
        // 使用 SwiftUI 材质实现“液态玻璃”效果（方案一）
        .background(.ultraThinMaterial)
        .onAppear {
            reloadFromCurrentFolder()
        }
        .onChange(of: currentFolder) { _ in
            reloadFromCurrentFolder()
        }
    }

    private func addFoldersViaPanel() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = true
        panel.prompt = "选择"
        if panel.runModal() == .OK {
            var changed = false
            for url in panel.urls {
                let p = url.path
                if !folders.contains(p) {
                    folders.append(p)
                    changed = true
                }
            }
            if currentFolder == nil { currentFolder = panel.urls.first?.path }
            if changed {
                // 触发 SwiftUI 刷新
                folders = Array(Set(folders)).sorted()
                reloadFromCurrentFolder()
            }
        }
    }

    private func reloadFromCurrentFolder() {
        guard let folderPath = currentFolder else { return }
        let imported = MarkdownStore.loadTodos(fromFolder: folderPath)
        // 仅用导入覆盖当前列表，以文件为真
        self.todos = imported
    }
}
