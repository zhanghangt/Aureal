import AppKit
import SwiftUI
import AuraCore

class StatusBarManager: ObservableObject {
    private var statusItem: NSStatusItem?
    private var viewModel: AuraViewModel?
    private var independentViewModel: AuraViewModel?
    
    @Published var isAnyDeviceOn: Bool = false
    @Published var totalDevices: Int = 0
    @Published var onDevices: Int = 0
    
    init() {
        setupStatusBar()
        startIndependentDeviceSearch()
    }
    
    private func startIndependentDeviceSearch() {
        independentViewModel = AuraViewModel()
        independentViewModel?.onDevicesUpdate = { [weak self] devices in
            self?.updateFromDevices(devices)
        }
        
        let bootTime = ProcessInfo.processInfo.systemUptime
        let isLikelyBootLaunch = bootTime < 60
        
        if isLikelyBootLaunch {
            DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) { [weak self] in
                self?.independentViewModel?.findDevices()
            }
        } else {
            independentViewModel?.findDevices()
        }
    }
    
    private func updateFromDevices(_ devices: [HIDDevice]) {
        totalDevices = devices.count
        onDevices = devices.filter { $0.isLightOn }.count
        isAnyDeviceOn = onDevices > 0
        
        updateStatusBarIcon()
        updateMenu()
    }
    
    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem?.button {
            updateStatusBarIcon()
            button.toolTip = "AURA 灯光控制"
        }
        
        updateMenu()
    }
    
    func setViewModel(_ viewModel: AuraViewModel) {
        self.viewModel = viewModel
        updateFromViewModel()
    }
    
    func updateFromViewModel() {
        guard let viewModel = viewModel else { return }
        
        totalDevices = viewModel.devices.count
        onDevices = viewModel.devices.filter { $0.isLightOn }.count
        isAnyDeviceOn = onDevices > 0
        
        updateStatusBarIcon()
        updateMenu()
    }
    
    private func updateStatusBarIcon() {
        guard let button = statusItem?.button else { return }
        
        button.image = nil
        
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 14, weight: .bold),
            .foregroundColor: NSColor.white,
            .paragraphStyle: paragraphStyle,
            .baselineOffset: -2
        ]
        
        let attributedString = NSAttributedString(string: "Aureal", attributes: attributes)
        button.attributedTitle = attributedString
        button.alignment = .center
    }
    
    private func updateMenu() {
        let menu = NSMenu()
        
        if totalDevices == 0 {
            let noDeviceItem = NSMenuItem(title: "未找到设备", action: nil, keyEquivalent: "")
            noDeviceItem.isEnabled = false
            menu.addItem(noDeviceItem)
            
            let activeViewModel = viewModel ?? independentViewModel
            if let retryCount = activeViewModel?.retryCount, retryCount > 0 {
                let retryItem = NSMenuItem(
                    title: "正在重试 (\(retryCount)/\(activeViewModel?.maxRetries ?? 5))...",
                    action: nil,
                    keyEquivalent: ""
                )
                retryItem.isEnabled = false
                menu.addItem(retryItem)
            }
        } else {
            let statusItem = NSMenuItem(
                title: "状态: \(isAnyDeviceOn ? "已开启 (\(onDevices)/\(totalDevices))" : "已关闭 (0/\(totalDevices))")",
                action: nil,
                keyEquivalent: ""
            )
            statusItem.isEnabled = false
            menu.addItem(statusItem)
        }
        
        menu.addItem(NSMenuItem.separator())
        
        let showWindowItem = NSMenuItem(title: "显示主窗口", action: #selector(showMainWindow), keyEquivalent: "w")
        showWindowItem.target = self
        menu.addItem(showWindowItem)
        
        menu.addItem(NSMenuItem.separator())
        
        if totalDevices > 0 {
            let allOnItem = NSMenuItem(title: "开启所有设备", action: #selector(turnAllOn), keyEquivalent: "o")
            allOnItem.target = self
            allOnItem.isEnabled = !isAnyDeviceOn
            menu.addItem(allOnItem)
            
            let allOffItem = NSMenuItem(title: "关闭所有设备", action: #selector(turnAllOff), keyEquivalent: "f")
            allOffItem.target = self
            allOffItem.isEnabled = isAnyDeviceOn
            menu.addItem(allOffItem)
            
            menu.addItem(NSMenuItem.separator())
        }
        
        let refreshItem = NSMenuItem(title: "刷新设备", action: #selector(refreshDevices), keyEquivalent: "r")
        refreshItem.target = self
        menu.addItem(refreshItem)
        
        menu.addItem(NSMenuItem.separator())
        
        let quitItem = NSMenuItem(title: "退出", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
        
        statusItem?.menu = menu
    }
    
    @objc private func showMainWindow() {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
        
        for window in NSApplication.shared.windows {
            window.makeKeyAndOrderFront(nil)
        }
    }
    
    @objc private func turnAllOn() {
        let activeViewModel = viewModel ?? independentViewModel
        activeViewModel?.devices.forEach { device in
            if !device.isLightOn {
                activeViewModel?.selectedDevice = device
                activeViewModel?.turnOn()
            }
        }
    }
    
    @objc private func turnAllOff() {
        let activeViewModel = viewModel ?? independentViewModel
        activeViewModel?.devices.forEach { device in
            if device.isLightOn {
                activeViewModel?.selectedDevice = device
                activeViewModel?.turnOff()
            }
        }
    }
    
    @objc private func refreshDevices() {
        let activeViewModel = viewModel ?? independentViewModel
        activeViewModel?.findDevices()
    }
    
    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}
