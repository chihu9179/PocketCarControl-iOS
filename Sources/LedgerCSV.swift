import Foundation

/// 与 Android 原版「能量账本 2.0」互通的标准 CSV（账本格式 v1）
/// 表头：账本格式,记录编号,日期时间,分类,实付金额,加油量 (L),充电量 (kWh),仪表里程 (km),优惠立减,备注,已加满,亮红灯
enum LedgerCSV {

    static let header: [String] = [
        "账本格式", "记录编号", "日期时间", "分类", "实付金额", "加油量 (L)",
        "充电量 (kWh)", "仪表里程 (km)", "优惠立减", "备注", "已加满", "亮红灯"
    ]

    static let maxRows = 50_000

    private static let outputFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f
    }()

    private static let inputFormatters: [DateFormatter] = {
        let formats = ["yyyy-M-d H:mm:ss", "yyyy-M-d H:mm"]
        return formats.map { fmt in
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.dateFormat = fmt
            f.isLenient = false
            return f
        }
    }()

    // MARK: - 导出

    static func export(_ entries: [LedgerEntry]) -> String {
        var text = "\u{FEFF}" + encodeRow(header)
        for e in entries {
            text += encodeRow(fields(of: e))
        }
        return text
    }

    private static func fields(of e: LedgerEntry) -> [String] {
        let isFuel = e.category == .fuel
        let isCharge = e.category == .charge
        let fuelText = (isFuel ? (e.quantity.map(NumberInput.plainString) ?? "") : "")
        let chargeText = (isCharge ? (e.quantity.map(NumberInput.plainString) ?? "") : "")
        return [
            "1",
            e.id,
            outputFormatter.string(from: e.date),
            e.category.rawValue,
            NumberInput.yuanString(e.amountCents),
            fuelText,
            chargeText,
            e.odometer.map(NumberInput.plainString) ?? "",
            e.discountCents.map(NumberInput.yuanString) ?? "",
            escapeNote(e.note),
            isFuel ? (e.fullTank ? "是" : "否") : "",
            isFuel ? (e.lowFuel ? "是" : "否") : ""
        ]
    }

    private static func encodeRow(_ values: [String]) -> String {
        let encoded = values.map { v -> String in
            "\"" + v.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return encoded.joined(separator: ",") + "\r\n"
    }

    /// 与 Android 原版一致：以 = + - @ 开头或带特殊前缀的备注加单引号，避免被表格软件当成公式
    private static func escapeNote(_ note: String) -> String {
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if let first = trimmed.first, "=+-@".contains(first) { return "'" + note }
        if note.hasPrefix("'") || note.hasPrefix("\t") || note.hasPrefix("\r") || note.hasPrefix("\n") { return "'" + note }
        return note
    }

    // MARK: - 导入

    struct ParseResult {
        var entries: [LedgerEntry] = []
        var duplicates: Int = 0
        var issues: [String] = []
    }

    private struct RowError: Error {
        let message: String
    }

    static func parse(_ input: String, existingIds: Set<String>) -> ParseResult {
        var result = ParseResult()
        let rows = parseRows(input)
        guard let headerRow = rows.first else {
            result.issues.append("CSV 文件为空")
            return result
        }

        let names = headerRow.map(normalize)
        func column(_ candidates: String...) -> Int {
            for candidate in candidates {
                let target = normalize(candidate)
                if let idx = names.firstIndex(of: target) { return idx }
            }
            return -1
        }

        let cFormat = column("账本格式")
        let cId = column("记录编号")
        let cWhen = column("日期时间", "记账时间", "消费时间")
        let cCategory = column("分类", "类别", "类型", "费用类型", "消费类型")
        let cAmount = column("实付金额", "实付金额 (¥)", "实付金额 (元)", "实付", "金额 (元)", "金额")
        let cFuel = column("加油量 (L)", "加油升数 (L)", "加油升数", "加油量", "升数")
        let cCharge = column("充电量 (kWh)", "充电量", "度数")
        let cEnergy = column("能量", "数量")
        let cOdometer = column("仪表里程 (km)", "仪表里程", "里程 (km)", "加油里程 (km)", "里程")
        let cDiscount = column("优惠立减", "优惠金额 (元)", "优惠金额", "优惠")
        let cNote = column("备注")
        let cFull = column("已加满", "是否加满")
        let cLow = column("亮红灯", "是否亮红灯")

        guard cWhen >= 0, cAmount >= 0 else {
            result.issues.append("CSV 表头需要包含「日期时间」和「实付金额」")
            return result
        }

        var seen = existingIds
        let headerCount = headerRow.count
        var rowCount = 0

        for (index, row) in rows.enumerated() {
            if index == 0 { continue }
            rowCount += 1
            if rowCount > maxRows {
                result.issues.append("CSV 超过 \(maxRows) 行，后续内容未导入")
                break
            }
            let lineNo = index + 1
            if row.allSatisfy({ $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) { continue }
            if row.count != headerCount {
                result.issues.append("第 \(lineNo) 行：列数与表头不一致")
                continue
            }
            func get(_ idx: Int) -> String {
                (idx >= 0 && idx < row.count) ? row[idx] : ""
            }
            do {
                let entry = try makeEntry(
                    get: get,
                    hasFormatColumn: cFormat >= 0,
                    cFormat: cFormat, cId: cId, cWhen: cWhen, cCategory: cCategory,
                    cAmount: cAmount, cFuel: cFuel, cCharge: cCharge, cEnergy: cEnergy,
                    cOdometer: cOdometer, cDiscount: cDiscount, cNote: cNote,
                    cFull: cFull, cLow: cLow
                )
                if seen.contains(entry.id) {
                    result.duplicates += 1
                } else {
                    seen.insert(entry.id)
                    result.entries.append(entry)
                }
            } catch let error as RowError {
                result.issues.append("第 \(lineNo) 行：\(error.message)")
            } catch {
                result.issues.append("第 \(lineNo) 行：无法解析")
            }
        }
        return result
    }

    private static func makeEntry(
        get: (Int) -> String,
        hasFormatColumn: Bool,
        cFormat: Int, cId: Int, cWhen: Int, cCategory: Int,
        cAmount: Int, cFuel: Int, cCharge: Int, cEnergy: Int,
        cOdometer: Int, cDiscount: Int, cNote: Int,
        cFull: Int, cLow: Int
    ) throws -> LedgerEntry {
        let formatText = get(cFormat).trimmingCharacters(in: .whitespacesAndNewlines)
        if hasFormatColumn && formatText != "1" {
            throw RowError(message: "账本格式版本不受支持")
        }

        let idText = get(cId).trimmingCharacters(in: .whitespacesAndNewlines)
        let entryId: String
        if idText.isEmpty {
            entryId = UUID().uuidString
        } else {
            guard let uuid = UUID(uuidString: idText), uuid.uuidString.caseInsensitiveCompare(idText) == .orderedSame else {
                throw RowError(message: "记录编号无效")
            }
            entryId = uuid.uuidString
        }

        guard let date = parseDate(get(cWhen)) else {
            throw RowError(message: "日期时间需为 年-月-日 时:分")
        }

        let fuelText = get(cFuel).trimmingCharacters(in: .whitespacesAndNewlines)
        let chargeText = get(cCharge).trimmingCharacters(in: .whitespacesAndNewlines)
        let kindText = get(cCategory).trimmingCharacters(in: .whitespacesAndNewlines)

        let category: LedgerCategory
        if kindText.isEmpty {
            if !fuelText.isEmpty { category = .fuel }
            else if !chargeText.isEmpty { category = .charge }
            else { category = .other }
        } else {
            guard let parsed = LedgerCategory.parse(kindText) else {
                throw RowError(message: "无法识别分类「\(kindText)」")
            }
            category = parsed
        }
        if category == .fuel && !chargeText.isEmpty {
            throw RowError(message: "分类与加油量或充电量不一致")
        }
        if category == .charge && !fuelText.isEmpty {
            throw RowError(message: "分类与加油量或充电量不一致")
        }

        var energyText = !fuelText.isEmpty ? fuelText : chargeText
        if energyText.isEmpty && category.hasQuantity {
            energyText = get(cEnergy).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        var quantity: Double? = nil
        if !energyText.isEmpty {
            guard category.hasQuantity else {
                throw RowError(message: "此分类没有加油量或充电量")
            }
            guard let q = NumberInput.decimal(energyText) else {
                throw RowError(message: "加油量或充电量需填写非负数，最多三位小数")
            }
            quantity = q
        }

        let amountText = get(cAmount).trimmingCharacters(in: .whitespacesAndNewlines)
        guard let amountCents = NumberInput.cents(amountText) else {
            throw RowError(message: "实付金额需填写非负金额，最多两位小数")
        }

        let discountText = get(cDiscount).trimmingCharacters(in: .whitespacesAndNewlines)
        var discountCents: Int? = nil
        if !discountText.isEmpty {
            guard let d = NumberInput.cents(discountText) else {
                throw RowError(message: "优惠金额需填写非负金额，最多两位小数")
            }
            discountCents = d
        }

        let odometerText = get(cOdometer).trimmingCharacters(in: .whitespacesAndNewlines)
        var odometer: Double? = nil
        if !odometerText.isEmpty {
            guard let o = NumberInput.decimal(odometerText) else {
                throw RowError(message: "仪表里程需填写非负数，最多三位小数")
            }
            odometer = o
        }

        var note = get(cNote)
        if hasFormatColumn && note.hasPrefix("'") { note.removeFirst() }

        let fullTank = try parseFlag(get(cFull), label: "已加满")
        let lowFuel = try parseFlag(get(cLow), label: "亮红灯")
        if (fullTank || lowFuel) && category != .fuel {
            throw RowError(message: "已加满和亮红灯仅用于加油记录")
        }

        return LedgerEntry(
            id: entryId,
            date: date,
            category: category,
            amountCents: amountCents,
            quantity: quantity,
            odometer: odometer,
            discountCents: discountCents,
            note: note,
            fullTank: fullTank,
            lowFuel: lowFuel
        )
    }

    private static func parseFlag(_ text: String, label: String) throws -> Bool {
        switch text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "", "否", "0", "false", "no":
            return false
        case "是", "1", "true", "yes", "已加满", "亮红灯":
            return true
        default:
            throw RowError(message: "\(label)需填写是或否")
        }
    }

    private static func parseDate(_ text: String) -> Date? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: "T", with: " ")
        guard !t.isEmpty else { return nil }
        for formatter in inputFormatters {
            if let d = formatter.date(from: t) { return d }
        }
        return nil
    }

    private static func normalize(_ name: String) -> String {
        return name
            .replacingOccurrences(of: "\u{FEFF}", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "（", with: "(")
            .replacingOccurrences(of: "）", with: ")")
            .replacingOccurrences(of: "￥", with: "¥")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
    }

    // MARK: - 极简 CSV 读取（支持引号、转义引号、CRLF / LF、UTF-8 BOM）

    private static func parseRows(_ input: String) -> [[String]] {
        var text = input
        if text.hasPrefix("\u{FEFF}") { text.removeFirst() }
        let chars = Array(text)
        var rows: [[String]] = []
        var fields: [String] = []
        var field = ""
        var inQuotes = false
        var i = 0
        let n = chars.count

        func endRow() {
            fields.append(field)
            field = ""
            rows.append(fields)
            fields = []
        }

        while i < n {
            let c = chars[i]
            if inQuotes {
                if c == "\"" {
                    if i + 1 < n && chars[i + 1] == "\"" {
                        field.append("\"")
                        i += 2
                        continue
                    }
                    inQuotes = false
                    i += 1
                    continue
                }
                if c == "\r" {
                    if i + 1 < n && chars[i + 1] == "\n" { i += 2 } else { i += 1 }
                    field.append("\n")
                    continue
                }
                field.append(c)
                i += 1
                continue
            }
            if c == "\"" {
                if field.isEmpty { inQuotes = true } else { field.append(c) }
                i += 1
                continue
            }
            if c == "," {
                fields.append(field)
                field = ""
                i += 1
                continue
            }
            if c == "\r" {
                if i + 1 < n && chars[i + 1] == "\n" { i += 1 }
                endRow()
                i += 1
                continue
            }
            if c == "\n" {
                endRow()
                i += 1
                continue
            }
            field.append(c)
            i += 1
        }
        if !field.isEmpty || !fields.isEmpty {
            endRow()
        }
        return rows
    }
}