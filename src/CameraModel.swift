import Foundation
import Combine
import CoreBluetooth

// 自定义错误类型
enum BluetoothError: Error {
    case notConnected
    case characteristicNotFound
    case writeFailed
    case subscribeFailed
    case connectionTimeout
}

enum CameraConnectState {
    case connected
    case connecting
    case disconnected
    case error
    
    // 添加辅助属性来检查状态
    var isConnected: Bool {
        if case .connected = self {
            return true
        }
        return false
    }
    
    var isDisconnected: Bool {
        if case .disconnected = self {
            return true
        }
        return false
    }
}

class CameraModel: NSObject {
    let camera: any CameraProtocol
    let peripheral: CBPeripheral
    private let centralManager: CBCentralManager
    
    @Published var connectState: CameraConnectState = .disconnected
    @Published var rssi: Int
    
    private var discoveredCharacteristics: [CBCharacteristic] = []
    private var connectContinuation: CheckedContinuation<Void, Error>?
    private var cancellables = Set<AnyCancellable>()
    
    init(camera: any CameraProtocol, peripheral: CBPeripheral, rssi: Int, centralManager: CBCentralManager) {
        self.camera = camera
        self.peripheral = peripheral
        self.rssi = rssi
        self.centralManager = centralManager
        
        super.init()
        peripheral.delegate = self
    }
    
    deinit {
        disconnect()
    }
    

    /// 读取RSSI
    private func readRSSI() {
        guard connectState.isConnected else { return }
        peripheral.readRSSI()
    }
    
    /// 发送信令
    func sendMessage(payload: Data) throws {
        guard connectState.isConnected else {
            throw BluetoothError.notConnected
        }
        
        guard let characteristic = discoveredCharacteristics.first(where: { $0.uuid == CBUUID(string: "xxx") }) else {
            throw BluetoothError.characteristicNotFound
        }
        
        let writeType: CBCharacteristicWriteType = characteristic.properties.contains(.writeWithoutResponse) ? .withoutResponse : .withResponse
        peripheral.writeValue(payload, for: characteristic, type: writeType)
    }
    
    /// 监听信令
    func startListening() throws {
        guard connectState.isConnected else {
            throw BluetoothError.notConnected
        }
        
        
        guard let characteristic = discoveredCharacteristics.first(where: { $0.uuid == CBUUID(string: "xxxx") }) else {
            throw BluetoothError.characteristicNotFound
        }
        
        peripheral.setNotifyValue(true, for: characteristic)
    }
    
    /// 连接设备
    func connect() {
        guard connectState.isDisconnected else { return }
        
        connectState = .connecting
        centralManager.connect(peripheral, options: nil)
    }
    
    /// 断开连接
    func disconnect() {
        guard !connectState.isDisconnected else { return }
        
        connectState = .disconnected
        centralManager.cancelPeripheralConnection(peripheral)
    }
    
    /// 更新信号强度
    func updateRSSI(_ newRSSI: NSNumber) {
        rssi = newRSSI.intValue
    }
    
    /// 处理连接成功
    func handleConnectionSuccess() {
        connectState = .connected
        connectContinuation?.resume()
        connectContinuation = nil
        
        // 发现服务
        peripheral.discoverServices([type(of: camera).serviceUUID])
    }
    
    /// 处理连接失败
    func handleConnectionFailure(_ error: Error) {
        connectState = .error
        connectContinuation?.resume(throwing: error)
        connectContinuation = nil
    }

}

// CBPeripheralDelegate 实现
extension CameraModel: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: Error?) {
        updateRSSI(RSSI)
    }
    
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        if let error = error {
            print("peripheral.didDiscoverServices failed: \(error.localizedDescription)")
            return
        }
        
        guard let services = peripheral.services else { return }
        
        for service in services {
            peripheral.discoverCharacteristics(nil, for: service)
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        if let error = error {
            print("peripheral.didDiscoverCharacteristicsFor failed \(error.localizedDescription)")
            return
        }
        
        guard let characteristics = service.characteristics else { return }
        
        discoveredCharacteristics.append(contentsOf: characteristics)
        
        for characteristic in characteristics {
            
            if characteristic.properties.contains(.notify) {
                peripheral.setNotifyValue(true, for: characteristic)
            }
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        
    }
    
    func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        
    }
    
    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        
    }
}
