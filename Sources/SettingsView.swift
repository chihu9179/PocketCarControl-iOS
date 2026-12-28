import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @State private var showReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section("关于") {
                    LabeledContent("名称", value: "口袋车控 iOS 移植版")
                    LabeledContent("版本", value: "2.0.0 (2)")
                    LabeledContent("系统要求", value: "iOS 16.0+（TrollStore）")
                    LabeledContent("包名", value: "com.yg.pocketcarcontrol")
                }

                Section("本机数据") {
                    LabeledContent("车辆档案", value: "\(store.vehicles.count) 辆")
                    LabeledContent("账本记录", value: "\(store.ledger.count) 条")
                    LabeledContent("车况记录", value: "\(store.readouts.count) 条")
                    Button(role: .destructive) {
                        showReset = true
                    } label: {
                        Label("清空账本与车况记录", systemImage: "trash")
                    }
                }

                Section("数据来源") {
                    Text("品牌库随 Android 原版更新：以 zjs215/pocket-car-control 仓库 main 分支 brand-packs 目录为准，当前为内置 4 个品牌 + 在线适配包 \(BrandCatalog.onlineBrands.count) 个，共 \(BrandCatalog.all.count) 个品牌。官方 GitHub 最新手机端发布为 phone-v0.10.3（构建号 233）。")
                        .font(.footnote)
                    Link("zjs215/pocket-car-control（Apache-2.0）",
                         destination: URL(string: "https://github.com/zjs215/pocket-car-control")!)
                    Link("项目官网 otorng.com", destination: URL(string: "https://otrong.com/")!)
                }

                Section("iOS 版能做什么") {
                    Text("能：用车账本 2.0（10 类支出、优惠立减、已加满/亮红灯标记、按周期统计费用构成、与 Android 互通的标准 CSV 导入导出）、车况速记、多车档案（我的车库）、品牌库（\(BrandCatalog.all.count) 个品牌资料）、蓝牙近场信号检测。")
                        .font(.footnote)
                    Text("做不到：原 Android 版的 AppWidgetHost 小组件托管、代点官方按钮控车、米家/小布语音指令、快捷磁贴、NFC 贴纸、小米手环/手表同步、蓝牙钥匙自动控锁。这些依赖 Android 系统能力，iOS 沙盒不允许跨应用读取或代点。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }

                Section("实验功能") {
                    NavigationLink {
                        BleScanView()
                    } label: {
                        Label("蓝牙近场检测", systemImage: "antenna.radiowaves.left.and.right")
                    }
                }
            }
            .navigationTitle("设置")
            .alert("清空账本与车况记录？", isPresented: $showReset) {
                Button("取消", role: .cancel) {}
                Button("清空", role: .destructive) { store.clearRecords() }
            } message: {
                Text("账本记录和车况记录都会被清空，车辆档案会保留。清空后无法恢复，建议先在账本页导出 CSV 备份。")
            }
        }
    }
}