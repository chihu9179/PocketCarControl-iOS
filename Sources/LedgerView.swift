import SwiftUI
import UniformTypeIdentifiers

extension LedgerCategory {
    /// 双色调图标色（取 Android 原版日间色调）
    var tint: Color {
        switch self {
        case .charge: return Color(red: 0.05, green: 0.54, blue: 0.36)
        case .fuel: return Color(red: 0.78, green: 0.40, blue: 0.02)
        case .parking: return Color(red: 0.01, green: 0.45, blue: 0.71)
        case .wash: return Color(red: 0.05, green: 0.51, blue: 0.45)
        case .toll: return Color(red: 0.66, green: 0.44, blue: 0.00)
        case .service: return Color(red: 0.29, green: 0.47, blue: 0.05)
        case .repair: return Color(red: 0.77, green: 0.18, blue: 0.27)
        case .insurance: return Color(red: 0.47, green: 0.21, blue: 0.91)
        case .inspection: return Color(red: 0.25, green: 0.21, blue: 0.76)
        case .other: return Color(red: 0.28, green: 0.33, blue: 0.41)
        }
    }

    var symbolName: String {
        switch self {
        case .charge: return "bolt.fill"
        case .fuel: return "fuelpump.fill"
        case .parking: return "parkingsign"
        case .wash: return "drop.fill"
        case .toll: return "road.lanes"
        case .service: return "wrench.and.screwdriver.fill"
        case .repair: return "hammer.fill"
        case .insurance: return "shield.lefthalf.filled"
        case .inspection: return "checkmark.seal.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }
}

struct LedgerView: View {
    @EnvironmentObject var store: AppStore
    @State private var showAdd = false
    @State private var filter: LedgerCategory? = nil
    @State private var period: LedgerPeriod = .month
    @State private var showImporter = false
    @State private var importMessage = ""
    @State private var showImportAlert = false

    private var visible: [LedgerEntry] { store.entries(period: period, category: filter) }
    private var stats: [CategoryStat] { store.breakdown(period: period) }
    private var periodTotal: Int { store.totalCents(period: period) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(period.rawValue)支出")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("¥\(NumberInput.yuanString(periodTotal))")
                                .font(.title2)
                                .bold()
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("共 \(store.ledger.count) 条记录")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("累计 ¥\(NumberInput.yuanString(store.totalCents(period: .all)))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    Picker("周期", selection: $period) {
                        ForEach(LedgerPeriod.allCases) { p in
                            Text(p.rawValue).tag(p)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("概览")
                }

                Section("费用构成（\(period.rawValue)）") {
                    if stats.isEmpty {
                        Text("暂无记录").foregroundColor(.secondary)
                    }
                    ForEach(stats) { s in
                        HStack(spacing: 10) {
                            Image(systemName: s.category.symbolName)
                                .foregroundColor(s.category.tint)
                                .frame(width: 22)
                            Text(s.category.rawValue)
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("¥\(NumberInput.yuanString(s.cents))")
                                    .font(.subheadline)
                                    .bold()
                                Text(percentText(s.cents))
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }

                Section("分类筛选") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            chip(title: "全部", selected: filter == nil, tint: .accentColor) { filter = nil }
                            ForEach(LedgerCategory.allCases) { c in
                                chip(title: c.shortLabel, selected: filter == c, tint: c.tint) {
                                    filter = (filter == c ? nil : c)
                                }
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section("记录（\(visible.count)）") {
                    if visible.isEmpty {
                        Text("暂无记录").foregroundColor(.secondary)
                    }
                    ForEach(visible) { e in
                        LedgerRow(entry: e)
                    }
                    .onDelete { indexSet in
                        let ids = Set(indexSet.map { visible[$0].id })
                        store.deleteLedger(ids: ids)
                    }
                }

                Section {
                    ShareLink(item: store.ledgerCSV()) {
                        Label("导出 CSV（与 Android 账本互通）", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        showImporter = true
                    } label: {
                        Label("导入 CSV", systemImage: "square.and.arrow.down")
                    }
                } footer: {
                    Text("CSV 采用 Android 原版「能量账本 2.0」的标准格式（账本格式 v1），可在 Android 与 iOS 之间互相导入导出；同时兼容导入 1.0.0 旧版 iOS 导出的 6 列 CSV。数据只保存在本机 Documents 目录。")
                }
            }
            .navigationTitle("用车账本")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAdd = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAdd) {
                AddLedgerView()
            }
            .fileImporter(isPresented: $showImporter,
                          allowedContentTypes: [.commaSeparatedText, .plainText, .text],
                          allowsMultipleSelection: false) { result in
                handleImport(result)
            }
            .alert("导入结果", isPresented: $showImportAlert) {
                Button("知道了", role: .cancel) {}
            } message: {
                Text(importMessage)
            }
        }
    }

    private func chip(title: String, selected: Bool, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.footnote)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(selected ? tint.opacity(0.20) : Color.secondary.opacity(0.12))
                .foregroundColor(selected ? tint : Color.secondary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func percentText(_ cents: Int) -> String {
        guard periodTotal > 0 else { return "0.0%" }
        return String(format: "%.1f%%", Double(cents) / Double(periodTotal) * 100.0)
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            importMessage = "选择文件失败：\(error.localizedDescription)"
            showImportAlert = true
        case .success(let urls):
            guard let url = urls.first else { return }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .utf16) else {
                    importMessage = "文件不是 UTF-8 / UTF-16 编码的文本 CSV"
                    showImportAlert = true
                    return
                }
                let summary = store.importLedgerCSV(text)
                var lines: [String] = []
                lines.append("新增 \(summary.added) 条，跳过重复 \(summary.duplicates) 条")
                if summary.issues.isEmpty {
                    lines.append("全部记录解析正常。")
                } else {
                    lines.append("有 \(summary.issues.count) 行未导入：")
                    lines.append(contentsOf: summary.issues.prefix(5))
                    if summary.issues.count > 5 { lines.append("……其余 \(summary.issues.count - 5) 行已省略") }
                }
                importMessage = lines.joined(separator: "\n")
                showImportAlert = true
            } catch {
                importMessage = "读取失败：\(error.localizedDescription)"
                showImportAlert = true
            }
        }
    }
}

struct LedgerRow: View {
    let entry: LedgerEntry

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: entry.category.symbolName)
                .foregroundColor(entry.category.tint)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(entry.category.rawValue).font(.headline)
                    if entry.category == .fuel && entry.fullTank {
                        Text("已加满")
                            .font(.caption2)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Color.secondary.opacity(0.15))
                            .clipShape(Capsule())
                    }
                    if entry.category == .fuel && entry.lowFuel {
                        Text("亮红灯")
                            .font(.caption2)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Color.orange.opacity(0.2))
                            .clipShape(Capsule())
                    }
                }
                Text(entry.date.formatted(date: .numeric, time: .shortened))
                    .font(.caption)
                    .foregroundColor(.secondary)
                if !entry.note.isEmpty {
                    Text(entry.note).font(.caption).foregroundColor(.secondary)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                Text("¥\(NumberInput.yuanString(entry.amountCents))").font(.headline)
                if let d = entry.discountCents, d > 0 {
                    Text("优惠 ¥\(NumberInput.yuanString(d))")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                if entry.category.hasQuantity, let q = entry.quantity {
                    Text("\(NumberInput.plainString(q)) \(entry.category.unitLabel)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                if let o = entry.odometer, o > 0 {
                    Text("\(Int(o)) km")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

struct AddLedgerView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var date = Date()
    @State private var category: LedgerCategory = .charge
    @State private var amountText = ""
    @State private var discountText = ""
    @State private var quantityText = ""
    @State private var odometerText = ""
    @State private var note = ""
    @State private var fullTank = false
    @State private var lowFuel = false

    private var amountCents: Int? { NumberInput.cents(amountText) }

    private var discountCents: Int? {
        if discountText.trimmingCharacters(in: .whitespaces).isEmpty { return nil }
        return NumberInput.cents(discountText)
    }

    private var discountInvalid: Bool {
        if discountText.trimmingCharacters(in: .whitespaces).isEmpty { return false }
        return NumberInput.cents(discountText) == nil
    }

    private var quantity: Double? {
        if quantityText.trimmingCharacters(in: .whitespaces).isEmpty { return nil }
        return NumberInput.decimal(quantityText)
    }

    private var quantityInvalid: Bool {
        if !category.hasQuantity { return false }
        if quantityText.trimmingCharacters(in: .whitespaces).isEmpty { return false }
        return NumberInput.decimal(quantityText) == nil
    }

    private var odometer: Double? {
        if odometerText.trimmingCharacters(in: .whitespaces).isEmpty { return nil }
        return NumberInput.decimal(odometerText)
    }

    private var odometerInvalid: Bool {
        if odometerText.trimmingCharacters(in: .whitespaces).isEmpty { return false }
        return NumberInput.decimal(odometerText) == nil
    }

    private var canSave: Bool {
        amountCents != nil && !discountInvalid && !quantityInvalid && !odometerInvalid
    }

    private var hintText: String {
        if !amountText.trimmingCharacters(in: .whitespaces).isEmpty && amountCents == nil {
            return "实付金额需填写非负金额，最多两位小数。"
        }
        if discountInvalid { return "优惠立减需填写非负金额，最多两位小数。" }
        if quantityInvalid { return "\(category == .charge ? "充电量" : "加油量")需填写非负数，最多三位小数。" }
        if odometerInvalid { return "仪表里程需填写非负数，最多三位小数。" }
        return ""
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("分类与时间") {
                    Picker("分类", selection: $category) {
                        ForEach(LedgerCategory.allCases) { c in
                            Text(c.rawValue).tag(c)
                        }
                    }
                    DatePicker("日期时间", selection: $date, displayedComponents: [.date, .hourAndMinute])
                }

                Section("金额") {
                    TextField("实付金额（元）", text: $amountText)
                        .keyboardType(.decimalPad)
                    TextField("优惠立减（元，可选）", text: $discountText)
                        .keyboardType(.decimalPad)
                }

                Section("用车数据") {
                    if category.hasQuantity {
                        TextField(category == .charge ? "充电量（kWh）" : "加油量（L）", text: $quantityText)
                            .keyboardType(.decimalPad)
                    }
                    TextField("仪表里程（km，可选）", text: $odometerText)
                        .keyboardType(.decimalPad)
                    if category == .fuel {
                        Toggle("已加满", isOn: $fullTank)
                        Toggle("亮红灯（油量告警）", isOn: $lowFuel)
                    }
                }

                Section {
                    TextField("备注（可选）", text: $note)
                } footer: {
                    if hintText.isEmpty {
                        Text("记录只保存在本机，可在账本页导出为标准 CSV 备份。")
                    } else {
                        Text(hintText).foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("新增账本记录")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(!canSave)
                }
            }
            .onChange(of: category) { newValue in
                if !newValue.hasQuantity { quantityText = "" }
                if newValue != .fuel {
                    fullTank = false
                    lowFuel = false
                }
            }
        }
    }

    private func save() {
        guard let cents = amountCents else { return }
        let entry = LedgerEntry(
            date: date,
            category: category,
            amountCents: cents,
            quantity: category.hasQuantity ? quantity : nil,
            odometer: odometer,
            discountCents: discountCents,
            note: note,
            fullTank: category == .fuel ? fullTank : false,
            lowFuel: category == .fuel ? lowFuel : false
        )
        store.addLedger(entry)
        dismiss()
    }
}