// 由 Android 原仓库的 brand-packs/*.json + active-brands.json 生成 iOS 的 Sources/BrandData.swift
// 用法（在项目根目录执行）：
//   BRAND_PACKS=/path/to/brand-packs node Tools/generate-branddata.js
// 不传 BRAND_PACKS 时默认读取项目根目录下的 brand-packs/ 目录。
const fs = require('fs');
const path = require('path');

const projectRoot = path.join(__dirname, '..');
const packDir = process.env.BRAND_PACKS || path.join(projectRoot, 'brand-packs');
const activeFile = path.join(packDir, 'active-brands.json');
const active = JSON.parse(fs.readFileSync(activeFile, 'utf8'));
const order = active.brands;

function swift(s) {
  return '"' + String(s)
    .replace(/\\/g, '\\\\')
    .replace(/"/g, '\\"')
    .replace(/\r/g, '')
    .replace(/\n/g, '\\n')
    .replace(/\t/g, '\\t') + '"';
}
function swiftArr(arr) {
  return '[' + arr.map(swift).join(', ') + ']';
}

// 没有 controls.actions 的包（如 deepal），从 ownerButtons.icons 的键推导动作清单
const ICON_LABEL = {
  locked: '车锁', unlocked: '车锁', lock: '车锁', unlock: '车锁',
  climateOff: '空调', climateOn: '空调', climate: '空调',
  trunkOff: '后备箱', trunkOn: '后备箱', trunk: '后备箱',
  find: '寻车', windowToggle: '车窗', window: '车窗',
  sentryOff: '哨兵模式', sentryOn: '哨兵模式', sentry: '哨兵模式'
};

function actionsOf(j) {
  const c = j.controls || {};
  if (Array.isArray(c.actions) && c.actions.length) {
    return c.actions.map(a => a.label || a.id);
  }
  if (j.ownerButtons && j.ownerButtons.icons) {
    const out = [];
    for (const k of Object.keys(j.ownerButtons.icons)) {
      const label = ICON_LABEL[k] || k;
      if (!out.includes(label)) out.push(label);
    }
    return out;
  }
  return [];
}

function packToSwift(file) {
  const j = JSON.parse(fs.readFileSync(path.join(packDir, file), 'utf8'));
  const key = file.replace(/\.json$/, '');
  const acts = actionsOf(j);
  const twoWheel = j.vehicle_type === 'two_wheel';
  const fg = !!(j.controls && j.controls.foregroundLaunch === true);
  const L = [];
  L.push('        Brand(');
  L.push('            id: ' + swift(key) + ',');
  L.push('            packId: ' + swift(j.id) + ',');
  L.push('            name: ' + swift(j.name) + ',');
  L.push('            source: .online,');
  L.push('            versionText: ' + swift('v' + j.version) + ',');
  L.push('            official: ' + swift(j.officialVersionName) + ',');
  L.push('            packageName: ' + swift(j.packageName) + ',');
  L.push('            widget: ' + swift(j.provider) + ',');
  L.push('            layout: ' + swift(j.layout || '') + ',');
  L.push('            summary: ' + swift(j.changeNotes || '') + ',');
  L.push('            actions: ' + swiftArr(acts) + ',');
  L.push('            namespace: ' + swift(j.id + '_EXTERNAL') + ',');
  L.push('            isTwoWheel: ' + twoWheel + ',');
  L.push('            needsForeground: ' + fg + ',');
  L.push('            minPhoneBuild: ' + (j.minPhoneVersionCode || 0));
  L.push('        )');
  return L.join('\n');
}

const online = order.map(k => packToSwift(k + '.json'));
const files = fs.readdirSync(packDir).filter(f => f.endsWith('.json') && f !== 'active-brands.json' && f !== 'release-app-links.json').map(f => f.replace(/\.json$/, '')).sort();
const missing = files.filter(f => !order.includes(f));
const unknown = order.filter(k => !files.includes(k));
if (missing.length || unknown.length) {
  console.error('active-brands.json 与 brand-packs 目录不一致，missing:', missing, 'unknown:', unknown);
  process.exit(1);
}

const builtin = `    static let builtinBrands: [Brand] = [
        Brand(id: "galaxy", packId: "GALAXY", name: "吉利银河", source: .builtin, versionText: "内置",
              official: "1.59.0", packageName: "com.geelygalaxy.customer",
              widget: "4×2 中号卡片（4 个动态功能槽）", layout: "",
              summary: "手机端内置、开箱即用。支持 4 个动态功能槽识别，自动识别车锁、空调、车窗微开、后备箱、寻车、车窗全开、极速升温、极速降温、净化、除霜、哨兵模式，并支持蓝牙钥匙近场自动解闭锁。",
              actions: ["车锁", "空调", "车窗微开", "后备箱", "寻车", "车窗全开", "极速升温", "极速降温", "净化", "除霜", "哨兵模式"],
              namespace: "GALAXY_V1", isTwoWheel: false, needsForeground: false, minPhoneBuild: 0),
        Brand(id: "geely", packId: "GEELY", name: "吉利汽车", source: .builtin, versionText: "内置",
              official: "3.58.0", packageName: "com.geely.consumer",
              widget: "4×2 中号卡片（四槽）", layout: "",
              summary: "手机端内置。同步总续航、油电百分比、状态提示与更新时间；四槽识别车锁、空调、寻车、车窗通风（通风方向待确认时不可执行）。",
              actions: ["车锁", "空调", "寻车", "车窗通风"],
              namespace: "GEELY_V1", isTwoWheel: false, needsForeground: false, minPhoneBuild: 0),
        Brand(id: "lynkco", packId: "LYNKCO", name: "中国版领克", source: .builtin, versionText: "内置",
              official: "4.2.9 / 4.3.0", packageName: "com.lynkco.customer",
              widget: "中型卡片（3 个可配置槽位）", layout: "",
              summary: "手机端内置。按控件描述或图标轮廓自动识别动作，支持蓝牙钥匙自动控锁及派发后 10 秒内同卡匹配确认弹窗自动提交。",
              actions: ["车锁", "车窗", "后备箱", "寻车", "发动机", "天窗", "快速升温", "快速降温", "充电口"],
              namespace: "LYNKCO_V1", isTwoWheel: false, needsForeground: false, minPhoneBuild: 0),
        Brand(id: "zeekr", packId: "ZEEKR", name: "极氪", source: .builtin, versionText: "内置",
              official: "5.1.0", packageName: "com.zeekrlife.mobile",
              widget: "大号卡片", layout: "",
              summary: "手机端内置。同步总续航、油电分项续航、电量百分比、充电提示与更新时间；自动识别车锁、空调、寻车及部分后备箱图标。",
              actions: ["车锁", "空调", "寻车", "后备箱"],
              namespace: "ZEEKR_V1", isTwoWheel: false, needsForeground: false, minPhoneBuild: 0)
    ]`;

const out = `// 本文件由 Tools/generate-branddata.js 根据 Android 原仓库 brand-packs/*.json 自动生成，请勿手改。
// 数据来源：zjs215/pocket-car-control（Apache-2.0）  brand-packs 目录
// 当前内容：4 个内置品牌 + ${online.length} 个在线适配包

import Foundation

enum BrandSource: String, Codable {
    case builtin
    case online
}

struct Brand: Identifiable, Hashable {
    let id: String
    let packId: String
    let name: String
    let source: BrandSource
    let versionText: String
    let official: String
    let packageName: String
    let widget: String
    let layout: String
    let summary: String
    let actions: [String]
    let namespace: String
    let isTwoWheel: Bool
    let needsForeground: Bool
    let minPhoneBuild: Int

    var sourceLabel: String {
        source == .builtin ? "手机内置" : "在线适配包 · 试用"
    }

    var vehicleLabel: String {
        isTwoWheel ? "两轮电动车" : "汽车"
    }

    var execLabel: String {
        if source == .builtin { return "内置直控（原 Android 端能力）" }
        return needsForeground ? "需跳转官方 App 执行" : "后台直控"
    }

    var versionLine: String {
        source == .builtin ? "适配 \\(official)" : "适配包 \\(versionText) · 官方 App \\(official)"
    }
}

enum BrandCatalog {
${builtin}

    static let onlineBrands: [Brand] = [
${online.join(',\n')}
    ]

    static let all: [Brand] = builtinBrands + onlineBrands

    static let carCount: Int = all.filter { !$0.isTwoWheel }.count
    static let twoWheelCount: Int = all.filter { $0.isTwoWheel }.count

    static func brand(id: String) -> Brand {
        all.first(where: { $0.id == id }) ?? builtinBrands[0]
    }

    static func search(_ query: String, filter: BrandFilter = .all) -> [Brand] {
        var items = all
        switch filter {
        case .all: break
        case .builtin: items = items.filter { $0.source == .builtin }
        case .online: items = items.filter { $0.source == .online }
        case .car: items = items.filter { !$0.isTwoWheel }
        case .twoWheel: items = items.filter { $0.isTwoWheel }
        }
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { return items }
        return items.filter {
            $0.name.localizedCaseInsensitiveContains(q)
                || $0.namespace.localizedCaseInsensitiveContains(q)
                || $0.packageName.localizedCaseInsensitiveContains(q)
                || $0.packId.localizedCaseInsensitiveContains(q)
                || $0.actions.contains(where: { $0.localizedCaseInsensitiveContains(q) })
        }
    }
}

enum BrandFilter: String, CaseIterable, Identifiable {
    case all = "全部"
    case builtin = "内置"
    case online = "在线"
    case car = "汽车"
    case twoWheel = "两轮"

    var id: String { rawValue }
}
`;

const dest = path.join(projectRoot, 'Sources', 'BrandData.swift');
fs.mkdirSync(path.dirname(dest), { recursive: true });
fs.writeFileSync(dest, out, 'utf8');
console.log('written', dest, 'online brands:', online.length, 'total bytes:', Buffer.byteLength(out));