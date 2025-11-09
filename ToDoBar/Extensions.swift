//
//  Extensions.swift
//  ToDoBar
//
//  Created by Pavel Makhov on 2022-08-24.
//

import Foundation
import Defaults

extension Defaults.Keys {
    static let todos = Key<Array<Todo>>("todos", default: [])
    // 选中的 Markdown 文件夹集合与当前文件夹
    static let folders = Key<Array<String>>("folders", default: [])
    static let currentFolder = Key<String?>("currentFolder", default: nil)
}

// 相对时间工具：将日期转为「xx分钟前/小时前/天前/周前/月前/年前」
extension Date {
    private static var ymdFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone.current
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func fromYMDString(_ s: String) -> Date? {
        return ymdFormatter.date(from: s)
    }

    func relativePastZHString(reference now: Date = Date()) -> String {
        let cal = Calendar.current
        // 若为未来时间，按 0 分钟前处理
        guard self <= now else { return "0分钟前" }

        let comps = cal.dateComponents([.year, .month, .weekOfYear, .day, .hour, .minute], from: self, to: now)
        if let y = comps.year, y >= 1 { return "\(y)年前" }
        if let m = comps.month, m >= 1 { return "\(m)月前" }
        if let w = comps.weekOfYear, w >= 1 { return "\(w)周前" }
        if let d = comps.day, d >= 1 { return "\(d)天前" }
        if let h = comps.hour, h >= 1 { return "\(h)小时前" }
        let mins = max(1, comps.minute ?? 0)
        return "\(mins)分钟前"
    }
}
