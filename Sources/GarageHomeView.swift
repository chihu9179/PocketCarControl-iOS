import SwiftUI

struct GarageHomeView: View {
    @EnvironmentObject var store: AppStore
    @State private var showReadoutSheet = false
    @State private var tipText = ""
    @State private var showTip = false

    private var vehicle: Vehicle { store.currentVehicle }
    private var brand: Brand { vehicle.brand }
    private var vehicleReadouts: [RangeReadout] { store.readoutsFor(vehicle) }
    private var latest: RangeReadout? { vehicleReadouts.first }

    var body: some View {
        NavigationStack {
            Form {
                Section("当前车辆") {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(vehicle.displayName).font(.headline)
                            Text(vehicle.plate.isEmpty ? brand.name : "\(brand.name) · \(vehicle.plate)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Text(brand.vehicleLabel)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    NavigationLink {
                        VehiclesView()
                    } label: {
                        Label("我的车库（\(store.vehicles.count) 辆）", systemImage: "car.2.fill")
                    }
                }

                Section("适配信息") {
                    LabeledContent("品牌", value: brand.name)
                    LabeledContent("来源", value: brand.sourceLabel)
                    LabeledContent("版本", value: brand.versionLine)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("官方 App 包名")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(brand.packageName)
                            .font(.system(.footnote, design: .monospaced))
                            .textSelection(.enabled)
                        Text("小组件组件")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.top, 2)
                        Text(brand.widget)
                            .font(.system(.footnote, design: .monospaced))
                            .textSelection(.enabled)
                    }
                    Text(brand.summary)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }

                Section("车况速记") {
                    if let r = latest {
                        HStack {
                            Text("最近记录")
                            Spacer()
                            Text("\(Int(r.range)) km · \(Int(r.battery))%")
                                .font(.headline)
                        }
                        Text(r.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption)
                            .foregroundColor(.secondary)
                        if !r.note.isEmpty {
                            Text(r.note).font(.footnote).foregroundColor(.secondary)
                        }
                    } else {
                        Text("还没有记录。点「新增车况」记下当前续航和电量。")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    Button {
                        showReadoutSheet = true
                    } label: {
                        Label("新增车况", systemImage: "plus.circle.fill")
                    }
                    if !vehicleReadouts.isEmpty {
                        NavigationLink {
                            ReadoutListView()
                        } label: {
                            Label("全部车况记录（\(vehicleReadouts.count)）", systemImage: "list.bullet.rectangle")
                        }
                    }
                }

                Section("车控动作（\(brand.actions.count) 项）") {
                    ForEach(brand.actions, id: \.self) { action in
                        Button {
                            tipText = "「\(brand.name) · \(action)」是官方小组件里的车控按钮。iOS 不允许 App 读取其它 App 的小组件内容，也不允许代点按钮，所以 iOS 版只展示动作清单，不代你执行。"
                            showTip = true
                        } label: {
                            HStack {
                                Image(systemName: "square.grid.2x2")
                                Text(action)
                            }
                        }
                    }
                    Text("以上动作来自 Android 原版适配包对官方小组件的识别规则，仅作品牌适配信息参考。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }

                Section("工具") {
                    NavigationLink {
                        BleScanView()
                    } label: {
                        Label("蓝牙近场检测（实验）", systemImage: "antenna.radiowaves.left.and.right")
                    }
                }

                Section("iOS 版说明") {
                    Text("原 Android 版通过 AppWidgetHost 托管官方 App 的桌面小组件并代点按钮。iOS 系统没有同等能力：App 读不到别的 App 的界面，也代点不了按钮。iOS 版保留的是可以做的部分：用车账本、车况速记、我的车库、品牌库、蓝牙信号检测。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("口袋车控")
            .sheet(isPresented: $showReadoutSheet) {
                AddReadoutView()
            }
            .alert("提示", isPresented: $showTip) {
                Button("知道了", role: .cancel) {}
            } message: {
                Text(tipText)
            }
        }
    }
}

// MARK: - 我的车库

struct VehiclesView: View {
    @EnvironmentObject var store: AppStore
    @State private var showAdd = false

    var body: some View {
        List {
            Section {
                ForEach(store.vehicles) { v in
                    NavigationLink {
                        VehicleEditView(vehicle: v)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(v.displayName).font(.headline)
                                Text(v.plate.isEmpty ? v.brand.name : "\(v.brand.name) · \(v.plate)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            if v.id == store.currentVehicleId {
                                Label("当前", systemImage: "checkmark.circle.fill")
                                    .font(.caption)
                                    .foregroundColor(.accentColor)
                            }
                        }
                    }
                }
                .onDelete { indexSet in
                    for index in indexSet.sorted(by: >) {
                        store.deleteVehicle(id: store.vehicles[index].id)
                    }
                }
            } header: {
                Text("车辆列表")
            } footer: {
                Text("左滑删除车辆，点进一辆车可以修改名称、品牌或设为当前车辆。至少保留一辆。")
            }
        }
        .navigationTitle("我的车库")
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
            NavigationStack {
                VehicleEditView(vehicle: nil)
            }
        }
    }
}

struct VehicleEditView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var vehicle: Vehicle
    @State private var isNew: Bool

    init(vehicle: Vehicle?) {
        if let v = vehicle {
            _vehicle = State(initialValue: v)
            _isNew = State(initialValue: false)
        } else {
            let defaultBrand = BrandCatalog.brand(id: "galaxy")
            _vehicle = State(initialValue: Vehicle(name: "", brandId: defaultBrand.id, plate: ""))
            _isNew = State(initialValue: true)
        }
    }

    private var brand: Brand { vehicle.brand }
    private var canDelete: Bool { !isNew && store.vehicles.count > 1 }

    var body: some View {
        Form {
            Section("车辆") {
                TextField("车辆名称（最多 10 个字）", text: $vehicle.name)
                    .onChange(of: vehicle.name) { newValue in
                        if newValue.count > 10 {
                            vehicle.name = String(newValue.prefix(10))
                        }
                    }
                TextField("车牌（可选）", text: $vehicle.plate)
            }

            Section("品牌") {
                Picker("品牌", selection: $vehicle.brandId) {
                    ForEach(BrandCatalog.all) { b in
                        Text("\(b.name)（\(b.source == .builtin ? "内置" : b.versionText)）").tag(b.id)
                    }
                }
                LabeledContent("来源", value: brand.sourceLabel)
                LabeledContent("版本", value: brand.versionLine)
                LabeledContent("官方 App 包名", value: brand.packageName)
                LabeledContent("车控动作", value: "\(brand.actions.count) 项")
                Text(brand.summary)
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }

            Section("操作") {
                Button {
                    save()
                } label: {
                    Label(isNew ? "添加这辆车" : "保存修改", systemImage: "checkmark.circle.fill")
                }
                if !isNew, vehicle.id != store.currentVehicleId {
                    Button {
                        store.updateVehicle(vehicle)
                        store.selectVehicle(id: vehicle.id)
                        dismiss()
                    } label: {
                        Label("设为当前车辆", systemImage: "car.fill")
                    }
                }
                if canDelete {
                    Button(role: .destructive) {
                        store.deleteVehicle(id: vehicle.id)
                        dismiss()
                    } label: {
                        Label("删除这辆车", systemImage: "trash")
                    }
                }
            }
        }
        .navigationTitle(isNew ? "新增车辆" : "编辑车辆")
        .toolbar {
            if isNew {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }

    private func save() {
        if isNew {
            store.addVehicle(vehicle)
        } else {
            store.updateVehicle(vehicle)
        }
        dismiss()
    }
}

// MARK: - 车况速记

struct AddReadoutView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var range = ""
    @State private var battery = ""
    @State private var note = ""

    private var ready: Bool {
        NumberInput.decimal(range) != nil && NumberInput.decimal(battery) != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("车辆") {
                    LabeledContent("当前车辆", value: store.currentVehicle.displayName)
                    LabeledContent("品牌", value: store.currentBrand.name)
                }
                Section("车况") {
                    TextField("续航 (km)", text: $range).keyboardType(.decimalPad)
                    TextField("电量 (%)", text: $battery).keyboardType(.decimalPad)
                    TextField("备注（可选）", text: $note)
                }
            }
            .navigationTitle("新增车况")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(!ready)
                }
            }
        }
    }

    private func save() {
        guard let r = NumberInput.decimal(range), let b = NumberInput.decimal(battery) else { return }
        let vehicle = store.currentVehicle
        store.addReadout(RangeReadout(date: Date(), vehicleId: vehicle.id, brandId: vehicle.brandId, range: r, battery: b, note: note))
        dismiss()
    }
}

struct ReadoutListView: View {
    @EnvironmentObject var store: AppStore

    private var items: [RangeReadout] { store.readoutsFor(store.currentVehicle) }

    var body: some View {
        List {
            if items.isEmpty {
                Text("暂无车况记录").foregroundColor(.secondary)
            }
            ForEach(items) { r in
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(Int(r.range)) km · \(Int(r.battery))%").font(.headline)
                    Text(BrandCatalog.brand(id: r.brandId).name)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(r.date.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundColor(.secondary)
                    if !r.note.isEmpty { Text(r.note).font(.footnote) }
                }
            }
            .onDelete { indexSet in
                let ids = Set(indexSet.map { items[$0].id })
                store.deleteReadout(ids: ids)
            }
        }
        .navigationTitle("车况记录")
    }
}