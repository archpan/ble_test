import Combine
import CoreBluetooth
import Foundation

/// 相机模型协议
protocol CameraProtocol: AnyObject {
    /// 设备名称描述
    static var modelString: String { get }
    
    /// 蓝牙服务UUID
    static var serviceUUID: CBUUID { get }
}

/// 具体相机1
class Camera1: CameraProtocol {
    static var serviceUUID: CBUUID {
        CBUUID(string: "0000XXXX-0000-1000-8000-00805F9B34FB")
    }
    
    static var modelString: String {
        return "Camera1"
    }
}

/// 具体相机2
class Camera2: CameraProtocol, ObservableObject {
    static var serviceUUID: CBUUID {
        CBUUID(string: "0000YYYY-0000-1000-8000-00805F9B34FB")
    }
    
    static var modelString: String {
        return "Camera2"
    }
}

class CameraFactory {
    /// 所有已知的相机类型
    private static let allCameraTypes: [any CameraProtocol.Type] = [Camera1.self, Camera2.self]
    
    /// 根据蓝牙广播数据创建具体的相机对象
    static func createCamera(from advertisementData: [String: Any], peripheral: CBPeripheral) -> (any CameraProtocol)? {
        guard let manufacturerData = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data,
              let modelString = parseModelString(from: manufacturerData)
        else {
            return nil
        }
        
        for cameraType in allCameraTypes {
            if modelString == cameraType.modelString {
                // 根据具体类型创建实例
                if cameraType == Camera1.self {
                    return Camera1()
                } else if cameraType == Camera2.self {
                    return Camera2()
                }
            }
        }
        
        return nil
    }
    
    /// 获取所有相机的serviceUUID，用于扫描
    static func getAllServiceUUIDs() -> [CBUUID] {
        return Set(allCameraTypes.map { $0.serviceUUID }).compactMap { $0 }
    }
    
    /// 解析广播数据中的型号字符串
    private static func parseModelString(from data: Data) -> String? {
        return String(data: data, encoding: .utf8)
    }
}
