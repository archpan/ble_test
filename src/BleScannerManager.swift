import Foundation
import Combine
import CoreBluetooth

class BleScannerManager: NSObject {
    private let centralManager: CBCentralManager!
    
    private var devicesMap: [UUID: CameraModel] = [:]
    
    @Published private(set) var discoveredDevices: [CameraModel] = []
    @Published var isScanning: Bool = false
    @Published var bluetoothState: CBManagerState = .unknown
    
    private var cancellables = Set<AnyCancellable>()
    
    override init() {
        centralManager = CBCentralManager(delegate: nil, queue: .main)
        super.init()
        centralManager.delegate = self
    }
    
    func startScanning() {
        guard bluetoothState == .poweredOn else { return }
        
        let serviceUUIDs = CameraFactory.getAllServiceUUIDs()
        centralManager.scanForPeripherals(withServices: serviceUUIDs.isEmpty ? nil : serviceUUIDs, options: nil)
        isScanning = true
    }
    
    func stopScanning() {
        centralManager.stopScan()
        isScanning = false
    }
    
    func connectToDevice(_ device: CameraModel) {
        device.connect()
    }
    
    func disconnectFromDevice(_ device: CameraModel) {
        device.disconnect()
    }
    
    
    // 更新发布的设备列表
    private func updateList() {
        discoveredDevices = Array(devicesMap.values)
    }
    
    // 移除设备
    func removeDevice(_ device: CameraModel) {
        let deviceId = device.peripheral.identifier
        devicesMap.removeValue(forKey: deviceId)
        updateList()
    }
    
    // 移除所有设备
    func clearDevices() {
        devicesMap.removeAll()
        updateList()
    }
}


extension BleScannerManager: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        bluetoothState = central.state
    }
    
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi: NSNumber) {
        handleDiscoveredPeripheral(peripheral, advertisementData: advertisementData, rssi: rssi)
    }
    
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        if let cameraModel = devicesMap[peripheral.identifier] {
            cameraModel.handleConnectionSuccess()
        }
    }
    
    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        if let cameraModel = devicesMap[peripheral.identifier] {
            cameraModel.handleConnectionFailure(error ?? BluetoothError.connectionTimeout)
        }
    }
    
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        if let cameraModel = devicesMap[peripheral.identifier] {
            cameraModel.connectState = .disconnected
        }
    }
    
    // 处理发现的设备
    private func handleDiscoveredPeripheral(_ peripheral: CBPeripheral, advertisementData: [String: Any], rssi: NSNumber) {
        let deviceId = peripheral.identifier
        
        if let existingDevice = devicesMap[deviceId] {
            return
        }
        
        // 无缓存时才创建新设备
        guard let camera = CameraFactory.createCamera(from: advertisementData, peripheral: peripheral) else {
            return
        }
        
        let cameraModel = CameraModel(
            camera: camera,
            peripheral: peripheral,
            rssi: rssi.intValue,
            centralManager: centralManager
        )
        
        devicesMap[deviceId] = cameraModel
        updateList()
    }
}
