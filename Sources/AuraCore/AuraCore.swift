import Foundation
import IOKit
import IOKit.hid

public let AsusUSBVendorID: Int = 0x0b05

public let AuraProductIDs: [Int] = [
    0x18f3,
    0x1872,
    0x1867,
    0x1889,
    0x19af,
]

public let AuraCommand: UInt8 = 0xec
public let AuraCommandLength = 65

public struct CommandColor: Hashable {
    public let r: UInt8
    public let g: UInt8
    public let b: UInt8
    
    public static let white = CommandColor(r: 0xff, g: 0xff, b: 0xff)
    public static let black = CommandColor(r: 0x00, g: 0x00, b: 0x00)
    public static let red = CommandColor(r: 0xff, g: 0x00, b: 0x00)
    public static let green = CommandColor(r: 0x00, g: 0xff, b: 0x00)
    public static let blue = CommandColor(r: 0x00, g: 0x00, b: 0xff)
    public static let yellow = CommandColor(r: 0xff, g: 0xff, b: 0x00)
    public static let cyan = CommandColor(r: 0x00, g: 0xff, b: 0xff)
    public static let magenta = CommandColor(r: 0xff, g: 0x00, b: 0xff)
    public static let orange = CommandColor(r: 0xff, g: 0xa5, b: 0x00)
    public static let purple = CommandColor(r: 0x80, g: 0x00, b: 0x80)
    public static let pink = CommandColor(r: 0xff, g: 0xc0, b: 0xcb)
    public static let lime = CommandColor(r: 0x00, g: 0xff, b: 0x00)
    public static let teal = CommandColor(r: 0x00, g: 0x80, b: 0x80)
    public static let lavender = CommandColor(r: 0xe6, g: 0xe6, b: 0xfa)
    public static let brown = CommandColor(r: 0xa5, g: 0x2a, b: 0x2a)
    public static let beige = CommandColor(r: 0xf5, g: 0xf5, b: 0xdc)
    public static let maroon = CommandColor(r: 0x80, g: 0x00, b: 0x00)
    public static let olive = CommandColor(r: 0x80, g: 0x80, b: 0x00)
    public static let coral = CommandColor(r: 0xff, g: 0x7f, b: 0x50)
    public static let navy = CommandColor(r: 0x00, g: 0x00, b: 0x80)
    public static let aqua = CommandColor(r: 0x00, g: 0xff, b: 0xff)
    public static let grey = CommandColor(r: 0x80, g: 0x80, b: 0x80)
    public static let silver = CommandColor(r: 0xc0, g: 0xc0, b: 0xc0)
    public static let gold = CommandColor(r: 0xff, g: 0xd7, b: 0x00)
    
    public static var random: CommandColor {
        CommandColor(
            r: UInt8.random(in: 0...255),
            g: UInt8.random(in: 0...255),
            b: UInt8.random(in: 0...255)
        )
    }
    
    public init(r: UInt8, g: UInt8, b: UInt8) {
        self.r = r
        self.g = g
        self.b = b
    }
    
    public init(hex: UInt32) {
        self.r = UInt8((hex >> 16) & 0xFF)
        self.g = UInt8((hex >> 8) & 0xFF)
        self.b = UInt8(hex & 0xFF)
    }
    
    public init?(hexString: String) {
        var hex = hexString.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        
        if hex.hasPrefix("#") {
            hex.removeFirst()
        }
        
        if hex.hasPrefix("0X") {
            hex.removeFirst(2)
        }
        
        guard hex.count == 6 else { return nil }
        
        var rgbValue: UInt64 = 0
        guard Scanner(string: hex).scanHexInt64(&rgbValue) else { return nil }
        
        self.r = UInt8((rgbValue >> 16) & 0xFF)
        self.g = UInt8((rgbValue >> 8) & 0xFF)
        self.b = UInt8(rgbValue & 0xFF)
    }
    
    public var hexString: String {
        String(format: "#%02X%02X%02X", r, g, b)
    }
    
    public func withBrightness(_ brightness: Double) -> CommandColor {
        let factor = max(0, min(1, brightness))
        return CommandColor(
            r: UInt8(Double(r) * factor),
            g: UInt8(Double(g) * factor),
            b: UInt8(Double(b) * factor)
        )
    }
}

public enum AuraDeviceType: String, CaseIterable {
    case mainboard = "主板芯片组"
    case memory = "内存"
    case cpu = "CPU"
    case gpu = "显卡"
    case keyboard = "键盘"
    case mouse = "鼠标"
    case headset = "耳机"
    case strip = "灯带"
    case fan = "风扇"
    case cooler = "散热器"
    case unknown = "其他"
    
    public var icon: String {
        switch self {
        case .mainboard: return "cpu"
        case .memory: return "memorychip"
        case .cpu: return "cpu.fill"
        case .gpu: return "rectangle.fill"
        case .keyboard: return "keyboard"
        case .mouse: return "pointy.fill"
        case .headset: return "headphones"
        case .strip: return "light.strip.horizontal"
        case .fan: return "fanblades"
        case .cooler: return "snowflake"
        case .unknown: return "questionmark.circle"
        }
    }
    
    public var color: String {
        switch self {
        case .mainboard: return "绿色"
        case .memory: return "蓝色"
        case .cpu: return "橙色"
        case .gpu: return "紫色"
        case .keyboard: return "青色"
        case .mouse: return "粉色"
        case .headset: return "黄色"
        case .strip: return "红色"
        case .fan: return "白色"
        case .cooler: return "浅蓝色"
        case .unknown: return "灰色"
        }
    }
    
    public static func detect(from name: String, productId: Int? = nil) -> AuraDeviceType {
        let lowercased = name.lowercased()
        
        if lowercased.contains("mainboard") || lowercased.contains("motherboard") || lowercased.contains("主板") {
            return .mainboard
        }
        if lowercased.contains("memory") || lowercased.contains("dram") || lowercased.contains("ram") || lowercased.contains("内存") {
            return .memory
        }
        if lowercased.contains("cpu") || lowercased.contains("processor") || lowercased.contains("处理器") {
            return .cpu
        }
        if lowercased.contains("gpu") || lowercased.contains("graphics") || lowercased.contains("显卡") {
            return .gpu
        }
        if lowercased.contains("keyboard") || lowercased.contains("键盘") {
            return .keyboard
        }
        if lowercased.contains("mouse") || lowercased.contains("鼠标") {
            return .mouse
        }
        if lowercased.contains("headset") || lowercased.contains("headphone") || lowercased.contains("耳机") {
            return .headset
        }
        if lowercased.contains("strip") || lowercased.contains("灯带") {
            return .strip
        }
        if lowercased.contains("fan") || lowercased.contains("风扇") {
            return .fan
        }
        if lowercased.contains("cooler") || lowercased.contains("散热") {
            return .cooler
        }
        
        if let pid = productId {
            if pid == 0x19af || pid == 0x18f3 || pid == 0x1872 || pid == 0x1867 || pid == 0x1889 {
                return .mainboard
            }
        }
        
        return .unknown
    }
}

public class HIDDevice: Identifiable, ObservableObject {
    public let id = UUID()
    public let device: IOHIDDevice
    public let name: String
    public let vendorId: Int
    public let productId: Int
    @Published public var isLightOn: Bool = false
    @Published public var currentColor: CommandColor = .white
    @Published public var currentEffect: AuraEffect = .static
    
    public var deviceType: AuraDeviceType {
        return AuraDeviceType.detect(from: name, productId: productId)
    }
    
    public init(device: IOHIDDevice) {
        self.device = device
        self.name = IOHIDDeviceGetProperty(device, kIOHIDProductKey as CFString) as? String ?? "Unknown"
        self.vendorId = IOHIDDeviceGetProperty(device, kIOHIDVendorIDKey as CFString) as? Int ?? 0
        self.productId = IOHIDDeviceGetProperty(device, kIOHIDProductIDKey as CFString) as? Int ?? 0
    }
}

public enum AuraUSBControllerError: Error {
    case commandTooLong
    case invalidResponse(code: IOReturn)
    case noDeviceFound
}

public struct AuraConnectedDevice {
    public let effectChannel: UInt8
    public let directChannel: UInt8
    public let numberOfLEDs: UInt8
    public let type: AuraConnectedDeviceType
}

public enum AuraConnectedDeviceType {
    case fixed
    case addressable
}

public struct AuraUSBDeviceConfiguration {
    private let data: Data
    
    public init(data: Data) {
        self.data = data
    }
    
    public var addressableChannelCount: UInt8 {
        data[0x02]
    }
    
    public var mainboardLEDCount: UInt8 {
        data[0x1b]
    }
    
    private func offsetForDevice(at index: UInt8) -> Int {
        return 6 * (Int(index) + 1)
    }
    
    public func addressableLEDCount(at index: UInt8) -> UInt8 {
        let offset = offsetForDevice(at: index)
        return data[offset + 0x0]
    }
    
    public var rootDevice: AuraConnectedDevice {
        AuraConnectedDevice(
            effectChannel: 0x0,
            directChannel: 0x4,
            numberOfLEDs: mainboardLEDCount,
            type: .fixed
        )
    }
    
    public var addressableDevices: [AuraConnectedDevice] {
        (0..<addressableChannelCount).map { index -> AuraConnectedDevice in
            AuraConnectedDevice(
                effectChannel: index + 1,
                directChannel: index,
                numberOfLEDs: addressableLEDCount(at: index),
                type: .addressable
            )
        }
    }
}

public class AuraUSBController {
    private let device: HIDDevice
    private var configurationData: Data?
    
    public init(device: HIDDevice) {
        self.device = device
    }
    
    public func setEffectOn(color: CommandColor = .white, effect: AuraEffect = .static) throws {
        try openDevice()
        
        print("Initializing device...")
        try getFirmwareVersion()
        Thread.sleep(forTimeInterval: 0.1)
        try getConfigurationTable()
        Thread.sleep(forTimeInterval: 0.1)
        
        if effect == .direct {
            print("Setting lights to on using Direct mode...")
            
            let channels: [(effectChannel: UInt8, directChannel: UInt8, ledCount: Int)] = [
                (0, 4, 8),
                (1, 0, 120),
                (2, 1, 120)
            ]
            
            for channel in channels {
                print("  Effect Channel \(channel.effectChannel), Direct Channel \(channel.directChannel)...")
                
                try setEffect(effect: .direct, effectChannel: channel.effectChannel)
                Thread.sleep(forTimeInterval: 0.05)
                
                let colors = [CommandColor](repeating: color, count: channel.ledCount)
                
                let chunkSize = 20
                let chunks = colors.chunked(into: chunkSize)
                
                for (index, chunk) in chunks.enumerated() {
                    let apply = index == chunks.count - 1
                    try setDirect(chunk, startLED: UInt8(index * chunkSize), channel: channel.directChannel, apply: apply)
                }
            }
        } else {
            print("Setting lights to on using built-in effect: \(effect.name)...")
            
            for effectChannel in 0...2 {
                print("  Effect Channel \(effectChannel)...")
                try setBuiltInEffect(effect: effect, color: color, effectChannel: UInt8(effectChannel))
                Thread.sleep(forTimeInterval: 0.05)
            }
            
            try commit()
            Thread.sleep(forTimeInterval: 0.05)
        }
        
        print("✓ All lights turned on with effect: \(effect.name)")
    }
    
    public func setEffectOn() throws {
        try setEffectOn(color: .white, effect: .static)
    }
    
    public func setBuiltInEffect(effect: AuraEffect, color: CommandColor, effectChannel: UInt8) throws {
        try setEffect(effect: effect, effectChannel: effectChannel)
        
        if effect.isColorable {
            Thread.sleep(forTimeInterval: 0.05)
            let isFixed = effectChannel == 0
            let ledCount = isFixed ? 8 : 1
            let colors = [CommandColor](repeating: color, count: ledCount)
            try setColors(colors, startLED: 0, channel: effectChannel, isFixed: isFixed)
        }
    }
    
    public func setEffectOff() throws {
        try openDevice()
        
        print("Initializing device...")
        try getFirmwareVersion()
        Thread.sleep(forTimeInterval: 0.1)
        try getConfigurationTable()
        Thread.sleep(forTimeInterval: 0.1)
        
        print("Setting lights to off...")
        
        for effectChannel in 0...2 {
            print("  Effect Channel \(effectChannel)...")
            try setEffect(effect: .off, effectChannel: UInt8(effectChannel))
            Thread.sleep(forTimeInterval: 0.05)
        }
        
        try commit()
        Thread.sleep(forTimeInterval: 0.05)
        
        print("✓ All lights turned off")
    }
    
    public func setDirectColor(_ color: CommandColor) throws {
        try openDevice()
        
        print("Initializing device...")
        try getFirmwareVersion()
        Thread.sleep(forTimeInterval: 0.1)
        try getConfigurationTable()
        Thread.sleep(forTimeInterval: 0.1)
        
        print("Setting direct color...")
        
        let channels: [(effectChannel: UInt8, directChannel: UInt8, ledCount: Int)] = [
            (0, 4, 8),
            (1, 0, 120),
            (2, 1, 120)
        ]
        
        for channel in channels {
            print("  Effect Channel \(channel.effectChannel), Direct Channel \(channel.directChannel)...")
            
            try setEffect(effect: .direct, effectChannel: channel.effectChannel)
            Thread.sleep(forTimeInterval: 0.05)
            
            let colors = [CommandColor](repeating: color, count: channel.ledCount)
            
            let chunkSize = 20
            let chunks = colors.chunked(into: chunkSize)
            
            for (index, chunk) in chunks.enumerated() {
                let apply = index == chunks.count - 1
                try setDirect(chunk, startLED: UInt8(index * chunkSize), channel: channel.directChannel, apply: apply)
            }
        }
        
        print("✓ Color set to RGB(\(color.r), \(color.g), \(color.b))")
    }
    
    private func setDirect(_ rgbs: [CommandColor], startLED: UInt8, channel: UInt8, apply: Bool) throws {
        try send(commandBytes: [
            AuraCommand,
            0x40,
            (apply ? 0x80 : 0x00) | channel,
            startLED,
            UInt8(rgbs.count)
        ] + rgbs.flatMap { [$0.r, $0.g, $0.b] })
    }
    
    private func getFirmwareVersion() throws {
        try send(commandBytes: [
            AuraCommand,
            0x82,
        ])
    }
    
    private func getConfigurationTable() throws -> AuraUSBDeviceConfiguration {
        try send(commandBytes: [
            AuraCommand,
            0xb0,
        ])
        
        Thread.sleep(forTimeInterval: 0.2)
        
        let report = UnsafeMutablePointer<UInt8>.allocate(capacity: AuraCommandLength)
        defer { report.deallocate() }
        
        var reportLength = AuraCommandLength
        
        let result = IOHIDDeviceGetReport(
            device.device,
            kIOHIDReportTypeInput,
            CFIndex(AuraCommand),
            report,
            &reportLength
        )
        
        if result != kIOReturnSuccess {
            print("Warning: Could not read configuration, using defaults")
            return AuraUSBDeviceConfiguration(data: Data(repeating: 0, count: 64))
        }
        
        let data = Data(bytes: report, count: reportLength)
        return AuraUSBDeviceConfiguration(data: data)
    }
    
    private func setEffect(effect: AuraEffect, effectChannel: UInt8) throws {
        try send(commandBytes: [
            AuraCommand,
            0x35,
            effectChannel,
            0x0,
            0x0,
            UInt8(effect.rawValue),
        ])
    }
    
    private func setColors(_ rgbs: [CommandColor], startLED: UInt8, channel: UInt8, isFixed: Bool) throws {
        if rgbs.isEmpty { return }
        
        let padding = [UInt8](repeating: 0, count: Int(startLED) * 3)
        
        try send(commandBytes: [
            AuraCommand,
            0x36,
            channel,
            isFixed ? 0xff : 0x0,
            0x0,
        ] + padding + rgbs.flatMap { [$0.r, $0.g, $0.b] })
    }
    
    private func commit() throws {
        try send(commandBytes: [
            AuraCommand,
            0x3f,
            0x55
        ])
    }
    
    private func openDevice() throws {
        let result = IOHIDDeviceOpen(device.device, IOOptionBits(kIOHIDOptionsTypeNone))
        if result != kIOReturnSuccess {
            throw AuraUSBControllerError.invalidResponse(code: result)
        }
    }
    
    private func send(commandBytes: [UInt8]) throws {
        guard commandBytes.count <= AuraCommandLength else {
            throw AuraUSBControllerError.commandTooLong
        }
        
        var bytes = commandBytes + [UInt8](repeating: 0, count: AuraCommandLength - commandBytes.count)
        
        let response = IOHIDDeviceSetReport(
            device.device,
            kIOHIDReportTypeOutput,
            CFIndex(AuraCommand),
            &bytes,
            bytes.count
        )
        
        if response != kIOReturnSuccess {
            throw AuraUSBControllerError.invalidResponse(code: response)
        }
    }
}

public enum AuraEffect: Int, CaseIterable {
    case off = 0
    case `static` = 1
    case breathing = 2
    case flashing = 3
    case spectrumCycle = 4
    case rainbow = 5
    case spectrumCycleBreathing = 6
    case chaseFade = 7
    case spectrumCycleChaseFade = 8
    case chase = 9
    case spectrumCycleChase = 10
    case spectrumCycleWave = 11
    case chaseRainbowPulse = 12
    case starryNight = 13
    case music = 14
    case direct = 0xff
    
    public var isColorable: Bool {
        switch self {
        case .off: return false
        case .static: return true
        case .breathing: return true
        case .flashing: return true
        case .spectrumCycle: return false
        case .rainbow: return false
        case .spectrumCycleBreathing: return false
        case .chaseFade: return true
        case .spectrumCycleChaseFade: return false
        case .chase: return true
        case .spectrumCycleChase: return false
        case .spectrumCycleWave: return false
        case .chaseRainbowPulse: return false
        case .starryNight: return false
        case .music: return false
        case .direct: return false
        }
    }
    
    public var name: String {
        switch self {
        case .off: return "关闭"
        case .static: return "静态"
        case .breathing: return "呼吸"
        case .flashing: return "闪烁"
        case .spectrumCycle: return "光谱循环"
        case .rainbow: return "彩虹"
        case .spectrumCycleBreathing: return "光谱呼吸"
        case .chaseFade: return "追逐渐变"
        case .spectrumCycleChaseFade: return "光谱追逐渐变"
        case .chase: return "追逐"
        case .spectrumCycleChase: return "光谱追逐"
        case .spectrumCycleWave: return "光谱波浪"
        case .chaseRainbowPulse: return "彩虹脉冲"
        case .starryNight: return "星空"
        case .music: return "音乐"
        case .direct: return "直接控制"
        }
    }
    
    public static var effects: [Self] {
        let hiddenEffects: [Self] = [.direct]
        return Self.allCases.filter { !hiddenEffects.contains($0) }
    }
}

public extension Array {
    func chunked(into size: Int) -> [[Element]] {
        guard size > 0 else { return [] }
        return stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}

public class DeviceFinder {
    public var foundDevices: [HIDDevice] = []
    public var timeoutOccurred = false
    
    public init() {}
    
    public func findAuraDevices() -> [HIDDevice] {
        let managerRef = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        
        var deviceMatches: [[String: Any]] = []
        for productId in AuraProductIDs {
            deviceMatches.append([
                kIOHIDProductIDKey: productId,
                kIOHIDVendorIDKey: AsusUSBVendorID
            ])
        }
        
        print("Looking for devices with VendorID: 0x\(String(AsusUSBVendorID, radix: 16))")
        print("ProductIDs: \(AuraProductIDs.map { "0x\(String($0, radix: 16))" })")
        
        IOHIDManagerSetDeviceMatchingMultiple(managerRef, deviceMatches as CFArray)
        
        IOHIDManagerScheduleWithRunLoop(
            managerRef,
            CFRunLoopGetCurrent(),
            CFRunLoopMode.defaultMode.rawValue
        )
        
        let openResult = IOHIDManagerOpen(managerRef, IOOptionBits(kIOHIDOptionsTypeNone))
        guard openResult == kIOReturnSuccess else {
            print("Failed to open HID Manager: \(openResult)")
            return []
        }
        
        print("HID Manager opened successfully")
        
        let matchingCallback: IOHIDDeviceCallback = { inContext, inResult, inSender, inIOHIDDeviceRef in
            let this: DeviceFinder = Unmanaged<DeviceFinder>.fromOpaque(inContext!).takeUnretainedValue()
            this.deviceAdded(inResult, inSender: inSender!, inIOHIDDeviceRef: inIOHIDDeviceRef)
        }
        
        IOHIDManagerRegisterDeviceMatchingCallback(
            managerRef,
            matchingCallback,
            Unmanaged.passUnretained(self).toOpaque()
        )
        
        print("Waiting for device callback (5 seconds timeout)...")
        
        let timeout: TimeInterval = 10.0
        CFRunLoopRunInMode(CFRunLoopMode.defaultMode, timeout, false)
        
        if let devicesSet = IOHIDManagerCopyDevices(managerRef) {
            let devices = devicesSet as! Set<IOHIDDevice>
            print("Checking \(devices.count) device(s) from HID Manager...")
            
            for device in devices {
                let hidDevice = HIDDevice(device: device)
                if !foundDevices.contains(where: { $0.productId == hidDevice.productId }) {
                    print("✓ Device found via direct query!")
                    print("  Name: \(hidDevice.name)")
                    print("  Vendor ID: 0x\(String(hidDevice.vendorId, radix: 16))")
                    print("  Product ID: 0x\(String(hidDevice.productId, radix: 16))")
                    print("  Type: \(hidDevice.deviceType.rawValue)")
                    foundDevices.append(hidDevice)
                }
            }
        }
        
        print("Total devices found: \(foundDevices.count)")
        return foundDevices
    }
    
    private func deviceAdded(_ inResult: IOReturn, inSender: UnsafeMutableRawPointer, inIOHIDDeviceRef: IOHIDDevice!) {
        let device = HIDDevice(device: inIOHIDDeviceRef)
        
        if !foundDevices.contains(where: { $0.productId == device.productId }) {
            print("✓ Device found via callback!")
            print("  Name: \(device.name)")
            print("  Vendor ID: 0x\(String(device.vendorId, radix: 16))")
            print("  Product ID: 0x\(String(device.productId, radix: 16))")
            print("  Type: \(device.deviceType.rawValue)")
            foundDevices.append(device)
        } else {
            print("  Device already in list: \(device.name)")
        }
    }
}

public func listAllHIDDevices() {
    print("\nListing all HID devices on system:")
    print("===================================")
    
    let managerRef = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
    IOHIDManagerSetDeviceMatching(managerRef, nil)
    
    IOHIDManagerScheduleWithRunLoop(
        managerRef,
        CFRunLoopGetCurrent(),
        CFRunLoopMode.defaultMode.rawValue
    )
    
    let openResult = IOHIDManagerOpen(managerRef, IOOptionBits(kIOHIDOptionsTypeNone))
    guard openResult == kIOReturnSuccess else {
        print("Failed to open HID Manager for listing: \(openResult)")
        return
    }
    
    CFRunLoopRunInMode(CFRunLoopMode.defaultMode, 0.5, false)
    
    guard let devicesSet = IOHIDManagerCopyDevices(managerRef) else {
        print("No devices found")
        return
    }
    
    let devices = devicesSet as! Set<IOHIDDevice>
    
    var asusDevices: [(name: String, vendorId: Int, productId: Int, usagePage: Int, usage: Int)] = []
    
    for device in devices {
        let name = IOHIDDeviceGetProperty(device, kIOHIDProductKey as CFString) as? String ?? "Unknown"
        let vendorId = IOHIDDeviceGetProperty(device, kIOHIDVendorIDKey as CFString) as? Int ?? 0
        let productId = IOHIDDeviceGetProperty(device, kIOHIDProductIDKey as CFString) as? Int ?? 0
        let usagePage = IOHIDDeviceGetProperty(device, kIOHIDPrimaryUsagePageKey as CFString) as? Int ?? 0
        let usage = IOHIDDeviceGetProperty(device, kIOHIDPrimaryUsageKey as CFString) as? Int ?? 0
        
        if vendorId == AsusUSBVendorID {
            asusDevices.append((name: name, vendorId: vendorId, productId: productId, usagePage: usagePage, usage: usage))
        }
    }
    
    if asusDevices.isEmpty {
        print("No ASUS devices (VendorID: 0x\(String(AsusUSBVendorID, radix: 16))) found")
    } else {
        print("Found \(asusDevices.count) ASUS device(s):")
        for (index, device) in asusDevices.enumerated() {
            print("  [\(index + 1)] \(device.name)")
            print("      Vendor ID: 0x\(String(device.vendorId, radix: 16))")
            print("      Product ID: 0x\(String(device.productId, radix: 16))")
            print("      Usage Page: 0x\(String(device.usagePage, radix: 16))")
            print("      Usage: 0x\(String(device.usage, radix: 16))")
            
            let isKnown = AuraProductIDs.contains(device.productId)
            let isLikelyController = device.usagePage == 0xFF00 || device.usagePage == 0xFF89
            
            if isKnown {
                print("      Status: ✓ SUPPORTED Aura Controller")
            } else if isLikelyController {
                print("      Status: ⚠️  POTENTIAL Aura Controller (add to AuraProductIDs)")
                print("      Suggested: Add 0x\(String(device.productId, radix: 16)) to AuraProductIDs array")
            } else {
                print("      Status: ✗ Not an Aura Controller")
            }
        }
    }
}

public func findAuraDevice() -> HIDDevice? {
    listAllHIDDevices()
    
    print("\nSearching for Aura device...")
    print("=============================")
    
    let finder = DeviceFinder()
    return finder.findAuraDevices().first
}

public func findAuraDevices() -> [HIDDevice] {
    listAllHIDDevices()
    
    print("\nSearching for Aura devices...")
    print("=============================")
    
    let finder = DeviceFinder()
    return finder.findAuraDevices()
}

public func groupDevicesByType(_ devices: [HIDDevice]) -> [AuraDeviceType: [HIDDevice]] {
    var grouped: [AuraDeviceType: [HIDDevice]] = [:]
    
    for device in devices {
        let type = device.deviceType
        if grouped[type] == nil {
            grouped[type] = []
        }
        grouped[type]?.append(device)
    }
    
    return grouped
}
