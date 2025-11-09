//
//  EventMonitor.swift
//  ToDoBar
//
//  统一封装本地/全局事件监听，用于在 Popover 外部点击时关闭。
//

import AppKit

final class EventMonitor {
  private var globalMonitor: Any?
  private var localMonitor: Any?
  private let mask: NSEvent.EventTypeMask
  private let handler: (NSEvent) -> Void

  init(mask: NSEvent.EventTypeMask, handler: @escaping (NSEvent) -> Void) {
    self.mask = mask
    self.handler = handler
  }

  func start() {
    // 全局：捕获事件即使当前 App 不激活
    if globalMonitor == nil {
      globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] event in
        self?.handler(event)
      }
    }
    // 本地：捕获投递到当前 App 的事件
    if localMonitor == nil {
      localMonitor = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
        self?.handler(event)
        return event
      }
    }
  }

  func stop() {
    if let gm = globalMonitor { NSEvent.removeMonitor(gm); globalMonitor = nil }
    if let lm = localMonitor { NSEvent.removeMonitor(lm); localMonitor = nil }
  }
}

