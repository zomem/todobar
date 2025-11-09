//
//  AppDelegate.swift
//  ToDoBar
//
//  Created by Pavel Makhov on 2022-08-24.
//

import Cocoa
import SwiftUI
import HotKey
import Defaults

@main
class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    
    var popover: NSPopover!
    var statusBarItem: NSStatusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    var hotKey: HotKey?  // Global hotkey（运行时注册，避免初始化时崩溃）
    var aboutWindow: NSWindow!
    private var eventMonitor: EventMonitor?
    
    @Default(.todos) var todos
    @Default(.folders) var folders
    @Default(.currentFolder) var currentFolder
    
    func applicationDidFinishLaunching(_ aNotification: Notification) {
        let contentView = ContentView()
        
        let popover = NSPopover()
        // 调整弹出面板尺寸：略窄一些、略高一些
        popover.contentSize = NSSize(width: 360, height: 520)
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: contentView)
        popover.delegate = self
        self.popover = popover
        
        guard let statusButton = statusBarItem.button else { return }
        // 优先使用 SF Symbols；若系统不支持则回退为替代图标或文本，确保菜单栏可见
        let primarySymbol = NSImage(systemSymbolName: "checklist", accessibilityDescription: nil)
        let fallbackSymbol = NSImage(systemSymbolName: "checkmark.circle", accessibilityDescription: nil)
        if let img = primarySymbol ?? fallbackSymbol {
            img.isTemplate = true
            statusButton.image = img
            statusButton.imagePosition = .imageOnly
        } else {
            statusButton.title = "✓"
        }
        statusButton.target = self
        statusButton.action = #selector(togglePopover(_:))
        statusBarItem.isVisible = true
        
        // 延迟注册全局热键，避免在 App 启动早期触发系统断言
        hotKey = HotKey(key: .x, modifiers: [.control, .shift])
        hotKey?.keyUpHandler = { self.togglePopover(nil) }
        
        NSApp.setActivationPolicy(.accessory)

        // 监听外部点击以可靠关闭 Popover（包含全局与本地事件）
        eventMonitor = EventMonitor(mask: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { [weak self] event in
            guard let self = self else { return }
            guard self.popover?.isShown == true else { return }

            // 若点击发生在 Popover 窗口内，则不处理（避免输入框点击导致关闭）
            if let popWindow = self.popover.contentViewController?.view.window,
               let eWindow = event.window, popWindow == eWindow {
                return
            }
            // 若点击发生在状态栏按钮区域内，交由按钮自身 action 处理，避免闪烁
            if let buttonRectOnScreen = self.statusButtonScreenRect() {
                let mousePoint = NSEvent.mouseLocation
                if buttonRectOnScreen.contains(mousePoint) {
                    return
                }
            }
            self.popover.performClose(event)
        }
    }
    
    @objc func togglePopover(_ sender: AnyObject?) {
        if let button = self.statusBarItem.button {
            if self.popover.isShown {
                self.popover.performClose(sender)
                self.eventMonitor?.stop()
            } else {
                // 在展示 Popover 前进行一次文件夹/文件存在性检测与数据同步
                self.pruneFoldersAndRefreshTodos()
                self.popover.show(relativeTo: button.bounds, of: button, preferredEdge: NSRectEdge.minY)
                self.eventMonitor?.start()
            }
        }
    }

    // 计算状态栏按钮在屏幕坐标系中的矩形，便于忽略该区域的点击
    private func statusButtonScreenRect() -> NSRect? {
        guard let button = statusBarItem.button, let window = button.window else { return nil }
        let rectInWindow = button.convert(button.bounds, to: nil)
        return window.convertToScreen(rectInWindow)
    }
    
    @objc
    func openAboutWindow(_: NSStatusBarButton?) {
        NSLog("Open about window")
        let contentView = AboutView()
        if aboutWindow != nil {
            aboutWindow.close()
        }
        aboutWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 240, height: 500),
            styleMask: [.closable, .titled],
            backing: .buffered,
            defer: false
        )
        
        aboutWindow.title = "About"
        aboutWindow.contentView = NSHostingView(rootView: contentView)
        aboutWindow.makeKeyAndOrderFront(nil)
        aboutWindow.styleMask.remove(.resizable)
        
        // allow the preference window can be focused automatically when opened
        NSApplication.shared.activate(ignoringOtherApps: true)
        
        let controller = NSWindowController(window: aboutWindow)
        controller.showWindow(self)
        
        aboutWindow.center()
        aboutWindow.orderFrontRegardless()
    }

    @objc
    func quit() {
        NSLog("User click Quit")
        NSApplication.shared.terminate(self)
    }

    // 当 Popover 因 .transient 行为或其他原因关闭时，确保停止事件监听
    func popoverWillClose(_ notification: Notification) {
        eventMonitor?.stop()
    }

    // MARK: - 数据校验与刷新
    /// 每次打开弹窗前：
    /// 1) 清理已被用户删除的文件夹；
    /// 2) 修正 currentFolder；
    /// 3) 从磁盘重新加载当前文件夹下的 todos；
    /// 这样可确保“每次点开弹窗时”列表都与真实文件一致。
    private func pruneFoldersAndRefreshTodos() {
        let fm = FileManager.default

        // 过滤存在且为目录的路径
        let existing: [String] = folders.filter { path in
            var isDir: ObjCBool = false
            let ok = fm.fileExists(atPath: path, isDirectory: &isDir)
            return ok && isDir.boolValue
        }

        if existing != folders {
            // 去重并排序，保证稳定显示顺序
            folders = Array(Set(existing)).sorted()
        }

        // 校正当前选中的文件夹
        if let cur = currentFolder, !folders.contains(cur) {
            currentFolder = folders.first
        } else if currentFolder == nil {
            currentFolder = folders.first
        }

        // 基于当前文件夹从磁盘加载 todos，若无有效文件夹则清空
        if let folderPath = currentFolder {
            todos = MarkdownStore.loadTodos(fromFolder: folderPath)
        } else {
            todos = []
        }
    }
}
