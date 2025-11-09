//
//  ToDo.swift
//  ToDoBar
//
//  Created by Pavel Makhov on 2022-08-24.
//

import Foundation
import Defaults

struct Todo: Codable, Defaults.Serializable {
    let text: String
    var isDone: Bool = false
    // 新增元数据：用于 Markdown 同步与分组展示
    var date: String? = nil          // 如："2025-11-09"
    var folder: String? = nil        // 选择的文件夹绝对路径
}
