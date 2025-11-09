import Foundation

enum MarkdownStore {
    private static var df: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func todayString() -> String {
        return df.string(from: Date())
    }

    @discardableResult
    static func writeNewTodo(text: String, toFolder folderPath: String) -> (date: String, fileURL: URL)? {
        let date = todayString()
        let folderURL = URL(fileURLWithPath: folderPath, isDirectory: true)
        let fileURL = folderURL.appendingPathComponent("\(date).md")

        do {
            let fm = FileManager.default
            if !fm.fileExists(atPath: fileURL.path) {
                let header = "# \(date)\n\n"
                try header.write(to: fileURL, atomically: true, encoding: .utf8)
            }

            let line = "- [ ] \(text)\n"
            if let fh = try? FileHandle(forWritingTo: fileURL) {
                defer { try? fh.close() }
                try fh.seekToEnd()
                if let data = line.data(using: .utf8) {
                    try fh.write(contentsOf: data)
                }
            } else {
                // fallback
                let existing = (try? String(contentsOf: fileURL)) ?? ""
                try (existing + line).write(to: fileURL, atomically: true, encoding: .utf8)
            }

            return (date, fileURL)
        } catch {
            NSLog("MarkdownStore.writeNewTodo error: \(error.localizedDescription)")
            return nil
        }
    }

    @discardableResult
    static func mark(todo: Todo, done: Bool) -> Bool {
        guard let folder = todo.folder, let date = todo.date else { return false }
        let folderURL = URL(fileURLWithPath: folder, isDirectory: true)
        let fileURL = folderURL.appendingPathComponent("\(date).md")
        do {
            let ts = timestampString()
            var lines = try String(contentsOf: fileURL, encoding: .utf8).components(separatedBy: .newlines)
            var modified = false
            for i in 0..<lines.count {
                var line = lines[i]
                if line.hasPrefix("- [ ] ") {
                    let body = String(line.dropFirst("- [ ] ".count))
                    if body == todo.text {
                        // 标记完成并追加时间戳
                        lines[i] = "- [x] \(todo.text) (\(ts))"
                        modified = true
                        break
                    }
                } else if line.hasPrefix("- [x] ") {
                    // 允许撤销完成：移除时间戳，标记为未完成
                    let body = String(line.dropFirst("- [x] ".count))
                    let clean = stripTrailingTimestamp(from: body)
                    if clean == todo.text {
                        if done {
                            // 已完成保持完成，但刷新时间戳
                            lines[i] = "- [x] \(todo.text) (\(ts))"
                        } else {
                            lines[i] = "- [ ] \(todo.text)"
                        }
                        modified = true
                        break
                    }
                }
            }
            if !modified && done {
                // 未找到对应行，附加一行已完成
                lines.append("- [x] \(todo.text) (\(ts))")
            } else if !modified && !done {
                lines.append("- [ ] \(todo.text)")
            }
            try lines.joined(separator: "\n").write(to: fileURL, atomically: true, encoding: .utf8)
            return true
        } catch {
            NSLog("MarkdownStore.mark error: \(error.localizedDescription)")
            return false
        }
    }

    @discardableResult
    static func remove(todo: Todo) -> Bool {
        guard let folder = todo.folder, let date = todo.date else { return false }
        let folderURL = URL(fileURLWithPath: folder, isDirectory: true)
        let fileURL = folderURL.appendingPathComponent("\(date).md")
        do {
            var lines = try String(contentsOf: fileURL, encoding: .utf8).components(separatedBy: .newlines)
            if let idx = lines.firstIndex(where: { line in
                if line.hasPrefix("- [ ] ") {
                    return String(line.dropFirst("- [ ] ".count)) == todo.text
                } else if line.hasPrefix("- [x] ") {
                    let body = String(line.dropFirst("- [x] ".count))
                    return stripTrailingTimestamp(from: body) == todo.text
                }
                return false
            }) {
                lines.remove(at: idx)
            }
            try lines.joined(separator: "\n").write(to: fileURL, atomically: true, encoding: .utf8)
            return true
        } catch {
            NSLog("MarkdownStore.remove error: \(error.localizedDescription)")
            return false
        }
    }

    /// 更新现有待办的文本内容，并同时保持完成状态与原有时间戳
    /// - Parameters:
    ///   - todo: 需要被更新的待办（通过其原文本/日期/文件夹定位）
    ///   - newText: 新文本
    /// - Returns: 是否成功写回文件
    @discardableResult
    static func update(todo: Todo, newText: String) -> Bool {
        guard let folder = todo.folder, let date = todo.date else { return false }
        let folderURL = URL(fileURLWithPath: folder, isDirectory: true)
        let fileURL = folderURL.appendingPathComponent("\(date).md")
        do {
            var lines = try String(contentsOf: fileURL, encoding: .utf8).components(separatedBy: .newlines)

            // 与 loadTodos 使用一致的匹配规则
            let undonePattern = #"^\s*[-*+]\s*\[\s\]\s+(.*)$"#
            let donePattern   = #"^\s*[-*+]\s*\[[xX]\]\s+(.*)$"#
            let undoneRegex = try? NSRegularExpression(pattern: undonePattern, options: [])
            let doneRegex = try? NSRegularExpression(pattern: donePattern, options: [])
            // 末尾时间戳：形如 " (YYYY-MM-DD HH:mm:ss)"
            let tsTailRegex = try? NSRegularExpression(pattern: #" \([0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}\)$"#, options: [])

            var modified = false
            for i in 0..<lines.count {
                let line = lines[i]
                let nsLine = line as NSString
                let range = NSRange(location: 0, length: nsLine.length)

                if let m = undoneRegex?.firstMatch(in: line, options: [], range: range), m.numberOfRanges >= 2 {
                    let text = nsLine.substring(with: m.range(at: 1))
                    if text == todo.text {
                        // 保持未完成样式
                        lines[i] = "- [ ] \(newText)"
                        modified = true
                        break
                    }
                }

                if let m = doneRegex?.firstMatch(in: line, options: [], range: range), m.numberOfRanges >= 2 {
                    let body = nsLine.substring(with: m.range(at: 1))
                    let oldText = stripTrailingTimestamp(from: body)
                    if oldText == todo.text {
                        var tsSuffix = ""
                        let bodyNS = body as NSString
                        let bodyRange = NSRange(location: 0, length: bodyNS.length)
                        if let tsMatch = tsTailRegex?.firstMatch(in: body, options: [], range: bodyRange) {
                            tsSuffix = bodyNS.substring(with: tsMatch.range)
                        }
                        lines[i] = "- [x] \(newText)\(tsSuffix)"
                        modified = true
                        break
                    }
                }
            }

            if modified {
                try lines.joined(separator: "\n").write(to: fileURL, atomically: true, encoding: .utf8)
                return true
            } else {
                // 未能匹配到目标行：兜底策略（基于当前完成状态追加一行）
                if todo.isDone {
                    // 保留时间戳为当前时间
                    let ts = timestampString()
                    lines.append("- [x] \(newText) (\(ts))")
                } else {
                    lines.append("- [ ] \(newText)")
                }
                try lines.joined(separator: "\n").write(to: fileURL, atomically: true, encoding: .utf8)
                return true
            }
        } catch {
            NSLog("MarkdownStore.update error: \(error.localizedDescription)")
            return false
        }
    }

    static func loadTodos(fromFolder folderPath: String) -> [Todo] {
        let fm = FileManager.default
        let folderURL = URL(fileURLWithPath: folderPath, isDirectory: true)
        guard let items = try? fm.contentsOfDirectory(at: folderURL, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else {
            return []
        }

        let mdFiles = items.filter { $0.pathExtension.lowercased() == "md" }
        var out: [Todo] = []

        // 兼容多种 Markdown 清单格式：支持缩进、-/*/+、[ ]、[x]/[X]、可选时间戳
        let undonePattern = #"^\s*[-*+]\s*\[\s\]\s+(.*)$"#
        let donePattern   = #"^\s*[-*+]\s*\[[xX]\]\s+(.*)$"#
        let undoneRegex = try? NSRegularExpression(pattern: undonePattern, options: [])
        let doneRegex = try? NSRegularExpression(pattern: donePattern, options: [])

        for fileURL in mdFiles {
            let fileName = fileURL.deletingPathExtension().lastPathComponent
            let dateStr = fileName
            guard let raw = try? String(contentsOf: fileURL, encoding: .utf8) else { continue }
            for line in raw.components(separatedBy: .newlines) {
                let nsLine = line as NSString
                let range = NSRange(location: 0, length: nsLine.length)

                if let m = undoneRegex?.firstMatch(in: line, options: [], range: range), m.numberOfRanges >= 2 {
                    let text = nsLine.substring(with: m.range(at: 1))
                    out.append(Todo(text: text, isDone: false, date: dateStr, folder: folderPath))
                    continue
                }

                if let m = doneRegex?.firstMatch(in: line, options: [], range: range), m.numberOfRanges >= 2 {
                    let body = nsLine.substring(with: m.range(at: 1))
                    let text = stripTrailingTimestamp(from: body)
                    out.append(Todo(text: text, isDone: true, date: dateStr, folder: folderPath))
                    continue
                }
            }
        }
        return out
    }

    private static func timestampString() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f.string(from: Date())
    }

    private static func stripTrailingTimestamp(from text: String) -> String {
        // 移除末尾形如 " (YYYY-MM-DD HH:mm:ss)" 的时间戳
        var t = text
        if let range = t.range(of: #" \([0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}\)$"#, options: [.regularExpression]) {
            t.removeSubrange(range)
        }
        return t
    }
}
