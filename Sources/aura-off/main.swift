import Foundation
import AuraCore

print("Aura Light Control - Turn Off Lights")
print("=====================================")

do {
    guard let hidDevice = findAuraDevice() else {
        print("Error: No Aura device found.")
        print("Please ensure your ASUS Aura device is connected.")
        exit(1)
    }
    
    print("Found device: \(hidDevice.name)")
    print("Vendor ID: 0x\(String(hidDevice.vendorId, radix: 16))")
    print("Product ID: 0x\(String(hidDevice.productId, radix: 16))")
    
    let controller = AuraUSBController(device: hidDevice)
    
    print("Turning off lights...")
    try controller.setEffectOff()
    
    print("✓ Lights turned off successfully!")
    
} catch AuraUSBControllerError.noDeviceFound {
    print("Error: No Aura device found.")
    exit(1)
} catch AuraUSBControllerError.commandTooLong {
    print("Error: Command too long.")
    exit(1)
} catch AuraUSBControllerError.invalidResponse(let code) {
    print("Error: Invalid response from device (code: \(code)).")
    exit(1)
} catch {
    print("Error: \(error.localizedDescription)")
    exit(1)
}
