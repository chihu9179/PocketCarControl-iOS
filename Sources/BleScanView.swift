import SwiftUI
import CoreBluetooth

struct BleDevice: Identifiable {
    let id: String
    let name: String
    let rssi: Int
}

final class BleScanner: NSObject, ObservableObject, CBCentralManagerDelegate {
    @Published var devices: [BleDevice] = []
    @Published var stateText: String = "未开始"
    private var central: CBCentralManager?

    func start() {
        devices = []
        stateText = "正在准备蓝牙…"
        central = CBCentralManager(delegate: self, queue: nil)
    }

    func stop() {
        central?.stopScan()
        stateText = "已停止"
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            stateText = "扫描中…"
            central.scanForPeripherals(withServices: nil,
                                       options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
        case .poweredOff:
            stateText = "蓝牙已关闭"
        case .unauthorized:
            stateText = "没有蓝牙权限"
        default:
            stateText = "蓝牙不可用"
        }
    }

    func centralManager(_ central: CBCentralManager,
                        didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any],
                        rssi RSSI: NSNumber) {
        let name = peripheral.name
            ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String)
            ?? "未命名设备"
        let d = BleDevice(id: peripheral.identifier.uuidString, name: name, rssi: RSSI.intValue)
        if let i = devices.firstIndex(where: { $0.id == d.id }) {
            devices[i] = d
        } else {
            devices.append(d)
        }
    }
}

struct BleScanView: View {
    @StateObject private var scanner = BleScanner()

    var body: some View {
        List {
            Section("扫描") {
                Text(scanner.stateText).foregroundColor(.secondary)
                Button("开始扫描") { scanner.start() }
                Button("停止") { scanner.stop() }
            }
            Section("附近蓝牙设备（\(scanner.devices.count)）") {
                ForEach(scanner.devices.sorted { $0.rssi > $1.rssi }) { d in
                    HStack {
                        Text(d.name)
                        Spacer()
                        Text("\(d.rssi) dBm").font(.caption).foregroundColor(.secondary)
                    }
                }
            }
            Section("说明") {
                Text("原 Android 版对吉利银河 / 领克提供蓝牙钥匙近场自动控锁。iOS 版只做 BLE 信号强度扫描（实验功能），不会自动解锁或上锁。")
                    .font(.footnote).foregroundColor(.secondary)
            }
        }
        .navigationTitle("蓝牙近场检测")
    }
}
