import Foundation

// MARK: - 车辆档案（多车）

struct Vehicle: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var brandId: String
    var plate: String

    init(id: String = UUID().uuidString, name: String = "", brandId: String = "galaxy", plate: String = "") {
        self.id = id
        self.name = name
        self.brandId = brandId
        self.plate = plate
    }

    var brand: Brand { BrandCatalog.brand(id: brandId) }

    var displayName: String {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return n.isEmpty ? brand.name : n
    }
}

// MARK: - 能量账本 2.0 分类（与 Android 原版 LedgerEntry.Category 对齐）

enum LedgerCategory: String, CaseIterable, Identifiable, Codable {
    case charge = "充电"
    case fuel = "加油"
    case parking = "停车"
    case wash = "洗车"
    case toll = "高速过路费"
    case service = "保养"
    case repair = "维修"
    case insurance = "保险"
    case inspection = "年检"
    case other = "其他"

    var id: String { rawValue }

    var shortLabel: String { self == .toll ? "高速" : rawValue }

    var hasQuantity: Bool { self == .charge || self == .fuel }

    /// 加油量 / 充电量的录入单位
    var inputUnit: String {
        switch self {
        case .charge: return "kWh（度）"
        case .fuel: return "L（升）"
        default: return ""
        }
    }

    /// 列表里展示数量时用的单位
    var unitLabel: String {
        switch self {
        case .charge: return "度"
        case .fuel: return "L"
        default: return ""
        }
    }

    /// 与 Android 原版 LedgerEntry.Category.fromLabel 一致的分类识别规则
    static func parse(_ text: String) -> LedgerCategory? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty { return nil }
        if let c = LedgerCategory(rawValue: t) { return c }
        switch t.uppercased() {
        case "CHARGE": return .charge
        case "FUEL": return .fuel
        case "PARKING": return .parking
        case "WASH": return .wash
        case "TOLL": return .toll
        case "SERVICE": return .service
        case "REPAIR": return .repair
        case "INSURANCE": return .insurance
        case "INSPECTION": return .inspection
        case "OTHER": return .other
        default: break
        }
        switch t {
        case "高速", "过路费", "高速过路", "通行费", "ETC": return .toll
        case "充电记录", "快充", "超充", "电费", "补能": return .charge
        case "加油记录", "油费": return .fuel
        case "停车费": return .parking
        case "洗车费": return .wash
        default: return nil
        }
    }
}

// MARK: - 账本记录

struct LedgerEntry: Identifiable, Codable, Hashable {
    var id: String = UUID().uuidString
    var date: Date = Date()
    var category: LedgerCategory = .charge
    /// 实付金额，单位：分
    var amountCents: Int = 0
    /// 加油量（L）或充电量（kWh），仅加油 / 充电有值
    var quantity: Double? = nil
    /// 仪表里程（km）
    var odometer: Double? = nil
    /// 优惠立减，单位：分
    var discountCents: Int? = nil
    var note: String = ""
    /// 已加满，仅加油记录使用
    var fullTank: Bool = false
    /// 亮红灯，仅加油记录使用
    var lowFuel: Bool = false

    var amount: Double { Double(amountCents) / 100.0 }
}

/// iOS 1.0.0 旧版的账本记录结构，仅用于把旧数据迁移到 2.0.0
struct LegacyLedgerEntry: Codable {
    var id: String?
    var date: Date?
    var kind: String?
    var amount: Double?
    var quantity: Double?
    var mileage: Double?
    var note: String?
}

// MARK: - 车况速记

struct RangeReadout: Identifiable, Codable, Hashable {
    var id: String = UUID().uuidString
    var date: Date = Date()
    /// 2.0.0 起按车辆归属；旧数据没有该字段时为 nil，按车辆品牌匹配
    var vehicleId: String? = nil
    var brandId: String = "galaxy"
    var range: Double = 0
    var battery: Double = 0
    var note: String = ""
}

// MARK: - 金额 / 数字输入解析

enum NumberInput {
    /// 把用户输入或 CSV 文本解析成「分」。最多两位小数，非负，上限与 Android 原版一致（99,999,999.99 元）
    static func cents(_ text: String) -> Int? {
        var t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        t = t.replacingOccurrences(of: "￥", with: "")
        t = t.replacingOccurrences(of: "¥", with: "")
        t = t.replacingOccurrences(of: ",", with: "")
        guard !t.isEmpty else { return nil }
        guard let value = Double(t), value.isFinite, value >= 0, value <= 99_999_999.99 else { return nil }
        let scaled = value * 100.0
        let rounded = scaled.rounded()
        if abs(scaled - rounded) > 0.000001 { return nil }
        return Int(rounded)
    }

    /// 解析非负小数（最多三位小数，上限 9,999,999）
    static func decimal(_ text: String) -> Double? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return nil }
        guard let value = Double(t), value.isFinite, value >= 0, value <= 9_999_999 else { return nil }
        let scaled = value * 1000.0
        if abs(scaled - scaled.rounded()) > 0.000001 { return nil }
        return value
    }

    /// 金额（分）输出为两位小数字符串，例如 12345 -> "123.45"
    static func yuanString(_ cents: Int) -> String {
        String(format: "%.2f", Double(cents) / 100.0)
    }

    /// 数量输出为不带多余零的十进制字符串，例如 12.50 -> "12.5"
    static func plainString(_ value: Double) -> String {
        if value == value.rounded() { return String(Int(value)) }
        return String(value)
    }
}