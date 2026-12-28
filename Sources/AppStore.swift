import Foundation
import Combine

enum LedgerPeriod: String, CaseIterable, Identifiable {
    case month = "本月"
    case year = "本年"
    case all = "全部"

    var id: String { rawValue }
}

struct CategoryStat: Identifiable {
    let category: LedgerCategory
    let cents: Int
    var id: String { category.rawValue }
}

struct ImportSummary {
    var added: Int
    var duplicates: Int
    var issues: [String]
}

final class AppStore: ObservableObject {
    @Published var vehicles: [Vehicle] = []
    @Published var currentVehicleId: String = ""
    @Published var ledger: [LedgerEntry] = []
    @Published var readouts: [RangeReadout] = []

    private let dir: URL

    private var vehiclesFile: URL { dir.appendingPathComponent("vehicles.json") }
    private var ledgerFile: URL { dir.appendingPathComponent("ledger.json") }
    private var readoutFile: URL { dir.appendingPathComponent("readouts.json") }

    init() {
        dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        load()
    }

    // MARK: - 加载与旧数据迁移

    private func load() {
        if let d = try? Data(contentsOf: vehiclesFile),
           let v = try? JSONDecoder().decode([Vehicle].self, from: d), !v.isEmpty {
            vehicles = v
        }
        if vehicles.isEmpty {
            // 首次启动或从 1.0.0 升级：用旧版「已选品牌」生成第一辆车
            let legacyBrand = UserDefaults.standard.string(forKey: "selectedBrandId") ?? "galaxy"
            let brandId = BrandCatalog.all.contains(where: { $0.id == legacyBrand }) ? legacyBrand : "galaxy"
            vehicles = [Vehicle(name: "我的车", brandId: brandId, plate: "")]
            saveVehicles()
        }
        if let saved = UserDefaults.standard.string(forKey: "currentVehicleId"),
           vehicles.contains(where: { $0.id == saved }) {
            currentVehicleId = saved
        } else {
            currentVehicleId = vehicles[0].id
        }

        if let d = try? Data(contentsOf: ledgerFile) {
            if let v = try? JSONDecoder().decode([LedgerEntry].self, from: d) {
                ledger = v.sorted { $0.date > $1.date }
            } else if let old = try? JSONDecoder().decode([LegacyLedgerEntry].self, from: d) {
                ledger = old.map { AppStore.migrate($0) }.sorted { $0.date > $1.date }
                saveLedger()
            }
        }

        if let d = try? Data(contentsOf: readoutFile),
           let v = try? JSONDecoder().decode([RangeReadout].self, from: d) {
            readouts = v.sorted { $0.date > $1.date }
        }
    }

    static func migrate(_ old: LegacyLedgerEntry) -> LedgerEntry {
        let category = LedgerCategory.parse(old.kind ?? "") ?? .other
        let cents = Int(((old.amount ?? 0) * 100).rounded())
        var quantity: Double? = nil
        if category.hasQuantity, let q = old.quantity, q > 0 { quantity = q }
        var odometer: Double? = nil
        if let m = old.mileage, m > 0 { odometer = m }
        var entryId = UUID().uuidString
        if let oldId = old.id, !oldId.isEmpty { entryId = oldId }
        return LedgerEntry(
            id: entryId,
            date: old.date ?? Date(),
            category: category,
            amountCents: max(0, cents),
            quantity: quantity,
            odometer: odometer,
            discountCents: nil,
            note: old.note ?? "",
            fullTank: false,
            lowFuel: false
        )
    }

    private func saveVehicles() {
        if let d = try? JSONEncoder().encode(vehicles) { try? d.write(to: vehiclesFile, options: .atomic) }
    }

    private func saveLedger() {
        if let d = try? JSONEncoder().encode(ledger) { try? d.write(to: ledgerFile, options: .atomic) }
    }

    private func saveReadouts() {
        if let d = try? JSONEncoder().encode(readouts) { try? d.write(to: readoutFile, options: .atomic) }
    }

    // MARK: - 车辆档案

    var currentVehicle: Vehicle {
        vehicles.first(where: { $0.id == currentVehicleId }) ?? vehicles.first ?? Vehicle(name: "我的车", brandId: "galaxy")
    }

    var currentBrand: Brand { currentVehicle.brand }

    func selectVehicle(id: String) {
        guard vehicles.contains(where: { $0.id == id }) else { return }
        currentVehicleId = id
        UserDefaults.standard.set(id, forKey: "currentVehicleId")
    }

    func addVehicle(_ vehicle: Vehicle) {
        vehicles.append(vehicle)
        saveVehicles()
        selectVehicle(id: vehicle.id)
    }

    func updateVehicle(_ vehicle: Vehicle) {
        guard let index = vehicles.firstIndex(where: { $0.id == vehicle.id }) else { return }
        vehicles[index] = vehicle
        saveVehicles()
    }

    func deleteVehicle(id: String) {
        guard vehicles.count > 1 else { return }
        vehicles.removeAll { $0.id == id }
        if currentVehicleId == id {
            selectVehicle(id: vehicles[0].id)
        }
        saveVehicles()
    }

    // MARK: - 能量账本

    func addLedger(_ entry: LedgerEntry) {
        ledger.append(entry)
        ledger.sort { $0.date > $1.date }
        saveLedger()
    }

    func deleteLedger(ids: Set<String>) {
        ledger.removeAll { ids.contains($0.id) }
        saveLedger()
    }

    func ledgerCSV() -> String {
        LedgerCSV.export(ledger)
    }

    func importLedgerCSV(_ text: String) -> ImportSummary {
        let existing = Set(ledger.map { $0.id.uppercased() })
        let parsed = LedgerCSV.parse(text, existingIds: existing)
        if !parsed.entries.isEmpty {
            ledger.append(contentsOf: parsed.entries)
            ledger.sort { $0.date > $1.date }
            saveLedger()
        }
        return ImportSummary(added: parsed.entries.count, duplicates: parsed.duplicates, issues: parsed.issues)
    }

    private func matches(_ date: Date, period: LedgerPeriod) -> Bool {
        let cal = Calendar.current
        switch period {
        case .all:
            return true
        case .year:
            return cal.component(.year, from: date) == cal.component(.year, from: Date())
        case .month:
            let a = cal.dateComponents([.year, .month], from: date)
            let b = cal.dateComponents([.year, .month], from: Date())
            return a.year == b.year && a.month == b.month
        }
    }

    func entries(period: LedgerPeriod, category: LedgerCategory?) -> [LedgerEntry] {
        ledger.filter { e in
            matches(e.date, period: period) && (category == nil || e.category == category)
        }
    }

    func totalCents(period: LedgerPeriod) -> Int {
        ledger.filter { matches($0.date, period: period) }.reduce(0) { $0 + $1.amountCents }
    }

    func breakdown(period: LedgerPeriod) -> [CategoryStat] {
        var sums: [LedgerCategory: Int] = [:]
        for e in ledger where matches(e.date, period: period) {
            sums[e.category, default: 0] += e.amountCents
        }
        return sums.map { CategoryStat(category: $0.key, cents: $0.value) }
            .sorted { $0.cents > $1.cents }
    }

    // MARK: - 车况速记

    func addReadout(_ readout: RangeReadout) {
        readouts.insert(readout, at: 0)
        readouts.sort { $0.date > $1.date }
        saveReadouts()
    }

    func deleteReadout(ids: Set<String>) {
        readouts.removeAll { ids.contains($0.id) }
        saveReadouts()
    }

    func readoutsFor(_ vehicle: Vehicle) -> [RangeReadout] {
        readouts.filter { r in
            if let vid = r.vehicleId { return vid == vehicle.id }
            // 1.0.0 旧记录没有 vehicleId，按品牌归属
            return r.brandId == vehicle.brandId
        }
    }

    // MARK: - 清空

    func clearRecords() {
        ledger = []
        readouts = []
        saveLedger()
        saveReadouts()
    }
}