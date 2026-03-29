import Foundation
import AuraCore

struct LastOperationRecord: Codable {
    let deviceVendorId: Int
    let deviceProductId: Int
    let deviceName: String
    let isLightOn: Bool
    let color: CommandColorData
    let effect: Int
    let brightness: Double
    let timestamp: Date
    
    struct CommandColorData: Codable {
        let r: UInt8
        let g: UInt8
        let b: UInt8
        
        init(from color: CommandColor) {
            self.r = color.r
            self.g = color.g
            self.b = color.b
        }
        
        func toCommandColor() -> CommandColor {
            return CommandColor(r: r, g: g, b: b)
        }
    }
}

class SettingsManager: ObservableObject {
    static let shared = SettingsManager()
    
    private let lastOperationKey = "lastOperationRecord"
    private let userDefaults = UserDefaults.standard
    
    @Published var lastOperation: LastOperationRecord?
    
    private init() {
        loadLastOperation()
    }
    
    func saveLastOperation(
        device: HIDDevice,
        isLightOn: Bool,
        color: CommandColor,
        effect: AuraEffect,
        brightness: Double
    ) {
        let record = LastOperationRecord(
            deviceVendorId: device.vendorId,
            deviceProductId: device.productId,
            deviceName: device.name,
            isLightOn: isLightOn,
            color: LastOperationRecord.CommandColorData(from: color),
            effect: effect.rawValue,
            brightness: brightness,
            timestamp: Date()
        )
        
        if let encoded = try? JSONEncoder().encode(record) {
            userDefaults.set(encoded, forKey: lastOperationKey)
            self.lastOperation = record
        }
    }
    
    func loadLastOperation() {
        guard let data = userDefaults.data(forKey: lastOperationKey),
              let record = try? JSONDecoder().decode(LastOperationRecord.self, from: data) else {
            self.lastOperation = nil
            return
        }
        
        self.lastOperation = record
    }
    
    func findMatchingDevice(in devices: [HIDDevice]) -> HIDDevice? {
        guard let record = lastOperation else { return nil }
        
        return devices.first { device in
            device.vendorId == record.deviceVendorId &&
            device.productId == record.deviceProductId &&
            device.name == record.deviceName
        }
    }
    
    func getLastEffect() -> AuraEffect? {
        guard let record = lastOperation else { return nil }
        return AuraEffect(rawValue: record.effect)
    }
    
    func getLastColor() -> CommandColor? {
        guard let record = lastOperation else { return nil }
        return record.color.toCommandColor()
    }
    
    func getLastBrightness() -> Double? {
        return lastOperation?.brightness
    }
    
    func getLastLightState() -> Bool? {
        return lastOperation?.isLightOn
    }
    
    func clearLastOperation() {
        userDefaults.removeObject(forKey: lastOperationKey)
        lastOperation = nil
    }
}
