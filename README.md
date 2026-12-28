# 口袋车控 iOS 16 移植版 v2.0.0（PocketCarControl-iOS）

基于开源项目 [zjs215/pocket-car-control](https://github.com/zjs215/pocket-car-control)（Apache-2.0）公开资料重新实现的 **iOS 16 · TrollStore（巨魔）** 版 App。
本版是在社区 1.0.0 移植版（zskjtm/PocketCarControl-iOS）的基础上重新对齐 Android 原版最新数据后的 **2.0.0 重建版**。

> 非官方、无关联：原项目是独立开发者维护的非官方开源辅助工具，与车企、小米、OPPO 无官方关联。本移植版同样是社区性质的个人移植，不是官方 iOS 版。

## 2.0.0 相对 1.0.0 更新了什么

| 模块 | 1.0.0 | 2.0.0 |
| --- | --- | --- |
| 品牌库 | 4 内置 + 17 在线适配包 | **4 内置 + 55 在线适配包 = 59 个品牌**（汽车 54 + 两轮电动车 5），数据取自原仓库 main 分支 `brand-packs/*.json` |
| 品牌资料 | 名称、版本、组件、动作 | 增加 官方 App 包名、适配包版本号、布局名、执行方式（后台直控 / 需跳转官方 App）、最低手机端构建号、语音命名空间、适配说明（changeNotes）；支持按 内置/在线/汽车/两轮 筛选与全文搜索 |
| 用车账本 | 3 分类（加油/充电/洗车），仅导出 | **能量账本 2.0**：10 个分类（充电、加油、停车、洗车、高速过路费、保养、维修、保险、年检、其他）、实付金额到分、优惠立减、加油量(L)/充电量(kWh)、仪表里程、已加满/亮红灯、按周期（本月/本年/全部）统计费用构成，**导出/导入与 Android 原版互通的标准 CSV（账本格式 v1）**，并兼容导入 1.0.0 旧版 6 列 CSV |
| 多车管理 | 单品牌下拉 | **多车档案「我的车库」**：可添加多辆车（名称、车牌、品牌），点选切换当前车辆，车况速记按车辆归属 |
| 车况速记 | 有 | 保留，按当前车辆展示，旧记录按品牌自动归属 |
| 数据迁移 | — | 自动迁移 1.0.0 的 `ledger.json`、`readouts.json` 与旧「已选品牌」 |
| 蓝牙近场检测 | 有 | 保留（实验功能） |

## 数据来源（可核对）

- 仓库：`zjs215/pocket-car-control` main 分支，目录 `brand-packs/`，每个品牌一个 JSON（schema 2）。
- 在线适配包共 55 个：aion、arcfox、avatr、baic、baojun、bestune、bluelink、buick、byd、changan、chery、cheryqq、deepal、exeed、fawvw、fengyunxing、firefly、forthing、gwm、hondaconnect、hongqi、icar、jetour、jinjian、jiyue、kia、landian、leapmotor、lixiang、mazda、mercedes、mg、neta、ninebot、nio、nissan、niu、onstar、onvo、qiankun、qiyuan、roewe、svw、tailg、trumpchi、volvo、voyah、vwanhui、wuling、xiaomi、xpeng、yadea、yipai、zhiji、venucia。
  - 其中两轮电动车 5 个：九号出行(ninebot)、雅迪智行(yadea)、台铃智能(tailg)、小牛电动(niu)、金箭智行(jinjian)。
  - 官方 README 当时写的是「52 个在线适配包」，但 main 分支 `brand-packs/` 实际已有 55 个（安吉星 onstar、大众安徽 vwanhui、启辰 venucia 是 README 尚未同步的 3 个），本版以实际 JSON 文件为准。
- 内置品牌 4 个（吉利银河 1.59.0 / 吉利汽车 3.58.0 / 中国版领克 4.2.9、4.3.0 / 极氪 5.1.0）资料取自原仓库 README「内置品牌」一节。
- 语音命名空间按原仓库 `BrandConfig.java` 规则 `id + "_EXTERNAL"` 生成；内置品牌为 GALAXY_V1 / GEELY_V1 / LYNKCO_V1 / ZEEKR_V1。
- 账本分类、CSV 表头与解析规则对照原仓库 `LedgerEntry.java`、`LedgerCsv.java` 实现。
- `Sources/BrandData.swift` 由 `Tools/generate-branddata.js` 自动生成，未手改。

## iOS 版与 Android 原版的边界（先看）

Android 原版的核心是 **AppWidgetHost 托管官方 App 的桌面小组件 + 代点官方按钮**（以及米家/小布语音、小米手环/手表同步、蓝牙钥匙自动控锁）。
**iOS 沙盒不允许 App 读取其它 App 的界面，也不允许代点其它 App 的按钮**，原版的核心车控在 iOS 上做不到，巨魔（TrollStore）只解决未签名 ipa 的安装与签名问题，不改变这条限制。

| 功能 | iOS 16 移植版 2.0.0 |
| --- | --- |
| 用车账本 2.0（10 分类、周期统计、CSV 导入导出） | ✅ |
| 车况速记（续航 / 电量历史） | ✅ |
| 多车档案（我的车库） | ✅ |
| 品牌库（59 个品牌资料） | ✅ |
| 蓝牙近场信号检测（只读 RSSI） | ✅ 实验功能 |
| AppWidgetHost 小组件车控 | ❌ iOS 无此能力 |
| 米家 / 小布语音、快捷磁贴、NFC 贴纸 | ❌ 依赖 Android |
| 小米手环 / 手表同步 | ❌ 依赖 Android / Vela |
| 银河 / 领克蓝牙钥匙自动控锁 | ❌ 只做 RSSI 扫描，不自动控锁 |

## 目录结构

```
PocketCarControl-iOS/
├── project.yml                          # XcodeGen 工程定义（版本 2.0.0，构建号 2）
├── Sources/
│   ├── PocketCarApp.swift               # @main 入口
│   ├── ContentView.swift                # TabView：车控 / 账本 / 品牌 / 设置
│   ├── GarageHomeView.swift             # 车控首页 + 我的车库(多车档案) + 车况速记
│   ├── LedgerView.swift                 # 能量账本 2.0（概览/费用构成/筛选/导入导出/新增）
│   ├── BrandListView.swift              # 品牌库（筛选、搜索、详情）
│   ├── BrandData.swift                  # 自动生成：4 内置 + 55 在线品牌数据
│   ├── Models.swift                     # Vehicle / LedgerCategory / LedgerEntry / RangeReadout / 数字解析
│   ├── LedgerCSV.swift                  # Android 互通标准 CSV 读写
│   ├── AppStore.swift                   # 本地 JSON 持久化、旧数据迁移、统计
│   ├── SettingsView.swift               # 设置
│   └── BleScanView.swift                # 蓝牙近场检测（CoreBluetooth）
├── Resources/
│   ├── Info.plist
│   └── Assets.xcassets/AppIcon.appiconset
├── Tools/
│   ├── generate-branddata.js            # 从 Android brand-packs 重新生成 BrandData.swift
│   └── check-swift.js                   # 轻量括号/字符串结构检查
├── Scripts/build_tipa.sh                # macOS 本机一键编译打包
├── PocketCarControl.entitlements        # full（platform-application + no-sandbox）
├── PocketCarControl.minimal.entitlements # 最小权限（默认）
└── .github/workflows/build-tipa.yml     # GitHub Actions 云端出 .ipa
```

## 怎么得到 .ipa

### 方式 A：GitHub Actions 云端构建（没有 Mac 也能用）

1. 在 GitHub 新建一个仓库（公开/私有都行），把 **本目录全部文件**（含 `.github/workflows/build-tipa.yml`、`project.yml`、`Sources/`、`Resources/`、`Scripts/`）推到 `main` 分支。
2. 仓库 → **Actions** → `build-tipa`。push 后会自动跑；也可以点 **Run workflow** 手动触发。
3. 构建成功后有两种取包方式：
   - 仓库 **Releases** 页会自动发布 `v2.0.0-build.<运行号>`，直接下载附件 `PocketCarControl-ios16-v2.0.0.ipa` / `.tipa`（这一方式在仓库公开时无需登录，手机浏览器也能直接下）。
   - 或在该次运行页底部 **Artifacts** 下载 `PocketCarControl-iOS-tipa`，解压得到 `PocketCarControl.ipa` / `.tipa`。
4. 传到 iPhone，用 **TrollStore** 打开安装（与 1.0.0 同包名 `com.yg.pocketcarcontrol`，可直接覆盖升级，本机数据自动迁移）。

> 说明：应用图标在仓库里以 `Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png.b64` 文本形式保存，`Scripts/build_tipa.sh` 在构建前会自动还原成 PNG。

### 方式 B：任意一台 Mac 本机构建

```bash
brew install xcodegen ldid-procursus
cd PocketCarControl-iOS
bash Scripts/build_tipa.sh
# 产物: build/PocketCarControl.tipa 和 build/PocketCarControl.ipa
```

若首次安装后启动异常，试 `ENT_MODE=full bash Scripts/build_tipa.sh`（默认 minimal）。

## 安装到 iPhone（TrollStore / 巨魔）

1. 系统 iOS 16（支持 TrollStore 的版本）。
2. 把 `PocketCarControl.ipa` 传到手机，TrollStore 里点开 → **Install**。
3. 首次打开会请求蓝牙（可选，用「蓝牙近场检测」才需要）。

## 本机数据与 CSV 互通

- 数据全部本地保存，开启 `UIFileSharingEnabled`，可在「文件」App → 我的 iPhone → 口袋车控 里看到：
  - `Documents/vehicles.json`：车辆档案
  - `Documents/ledger.json`：账本记录（2.0.0 结构）
  - `Documents/readouts.json`：车况速记
- 导出 CSV 表头（Android 账本格式 v1）：
  `账本格式,记录编号,日期时间,分类,实付金额,加油量 (L),充电量 (kWh),仪表里程 (km),优惠立减,备注,已加满,亮红灯`
  - 每行以 `"1"` 开头；备注以 `= + - @` 等开头时自动加单引号防公式注入，导入时自动去掉。
  - 导入时按「记录编号」去重；同时兼容 1.0.0 旧版 6 列 CSV（日期,类型,金额,数量,里程(km),备注）。

## 从 Android 原仓库更新品牌数据

1. 取 `zjs215/pocket-car-control` 仓库的 `brand-packs/` 整个目录（含 `active-brands.json` 与各品牌 JSON）。
2. 在本项目根目录执行：

```bash
BRAND_PACKS=/path/to/brand-packs node Tools/generate-branddata.js
node Tools/check-swift.js
```

3. 重新提交并在 Actions / Mac 上构建即可。

## 说明

- Bundle ID：`com.yg.pocketcarcontrol`；版本 2.0.0 (2)；最低 iOS 16.0；仅 iPhone。
- 本移植版没有复制 Android 原版的 Java 代码，而是按原项目公开的功能/品牌资料用 SwiftUI 重写。
- 原项目许可证：Apache-2.0；原项目地址：https://github.com/zjs215/pocket-car-control
- 1.0.0 旧版 iOS 移植参考：https://github.com/zskjtm/PocketCarControl-iOS