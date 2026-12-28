import SwiftUI

struct BrandListView: View {
    @State private var query = ""
    @State private var filter: BrandFilter = .all

    private var results: [Brand] { BrandCatalog.search(query, filter: filter) }
    private var builtinResults: [Brand] { results.filter { $0.source == .builtin } }
    private var onlineResults: [Brand] { results.filter { $0.source == .online } }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("筛选", selection: $filter) {
                        ForEach(BrandFilter.allCases) { f in
                            Text(f.rawValue).tag(f)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("品牌资源中心")
                } footer: {
                    Text("数据取自 Android 原仓库 main 分支 brand-packs：内置 \(BrandCatalog.builtinBrands.count) 个品牌 + 在线适配包 \(BrandCatalog.onlineBrands.count) 个，合计 \(BrandCatalog.all.count) 个（汽车 \(BrandCatalog.carCount) 个、两轮电动车 \(BrandCatalog.twoWheelCount) 个）。")
                }

                if !builtinResults.isEmpty {
                    Section("手机内置品牌（\(builtinResults.count)）") {
                        ForEach(builtinResults) { b in
                            NavigationLink {
                                BrandDetailView(brand: b)
                            } label: {
                                BrandRow(brand: b)
                            }
                        }
                    }
                }

                if !onlineResults.isEmpty {
                    Section("在线品牌适配包（\(onlineResults.count)）") {
                        ForEach(onlineResults) { b in
                            NavigationLink {
                                BrandDetailView(brand: b)
                            } label: {
                                BrandRow(brand: b)
                            }
                        }
                    }
                }

                if results.isEmpty {
                    Section {
                        Text("没有找到匹配的品牌").foregroundColor(.secondary)
                    }
                }
            }
            .searchable(text: $query, prompt: "搜索品牌、动作、包名或命名空间")
            .navigationTitle("品牌库")
        }
    }
}

struct BrandRow: View {
    let brand: Brand

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(brand.name).font(.headline)
                    if brand.isTwoWheel {
                        Text("两轮")
                            .font(.caption2)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Color.secondary.opacity(0.15))
                            .clipShape(Capsule())
                    }
                }
                Text("\(brand.sourceLabel) · \(brand.versionLine)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Text("\(brand.actions.count) 项")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

struct BrandDetailView: View {
    let brand: Brand

    var body: some View {
        List {
            Section("品牌") {
                LabeledContent("名称", value: brand.name)
                LabeledContent("类型", value: brand.vehicleLabel)
                LabeledContent("来源", value: brand.sourceLabel)
                LabeledContent("适配版本", value: brand.source == .builtin ? "内置（随手机端）" : brand.versionText)
                LabeledContent("官方 App 版本", value: brand.official)
                LabeledContent("语音命名空间", value: brand.namespace)
            }

            Section("官方小组件") {
                VStack(alignment: .leading, spacing: 2) {
                    Text("官方 App 包名").font(.caption).foregroundColor(.secondary)
                    Text(brand.packageName).font(.system(.footnote, design: .monospaced)).textSelection(.enabled)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("小组件组件").font(.caption).foregroundColor(.secondary)
                    Text(brand.widget).font(.system(.footnote, design: .monospaced)).textSelection(.enabled)
                }
                if !brand.layout.isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("布局").font(.caption).foregroundColor(.secondary)
                        Text(brand.layout).font(.system(.footnote, design: .monospaced)).textSelection(.enabled)
                    }
                }
                LabeledContent("执行方式", value: brand.execLabel)
                if brand.minPhoneBuild > 0 {
                    LabeledContent("最低手机端构建号", value: "\(brand.minPhoneBuild)（Android 原版）")
                }
            }

            Section("适配说明") {
                Text(brand.summary)
            }

            Section("支持的车控动作（\(brand.actions.count)）") {
                ForEach(brand.actions, id: \.self) { a in
                    Text(a)
                }
            }

            Section("iOS 版提示") {
                Text("以上是 Android 原版适配包对官方小组件的识别规则。iOS 没有 AppWidgetHost 这类跨应用托管能力，读不到也代点不了官方小组件，这里的包名、组件与动作清单仅供了解与对照。")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        }
        .navigationTitle(brand.name)
    }
}