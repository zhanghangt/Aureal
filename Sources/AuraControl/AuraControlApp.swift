import SwiftUI
import AuraCore

class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.accessory)
        
        DispatchQueue.main.async {
            for window in NSApplication.shared.windows {
                window.orderOut(nil)
            }
        }
        
        let bootTime = ProcessInfo.processInfo.systemUptime
        let isLikelyBootLaunch = bootTime < 60
        
        if isLikelyBootLaunch {
            print("Detected boot launch, adding initial delay...")
            DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) {
                NotificationCenter.default.post(name: NSNotification.Name("BootLaunchReady"), object: nil)
            }
        }
    }
    
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            showMainWindow()
        }
        return true
    }
    
    func showMainWindow() {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
        
        for window in NSApplication.shared.windows {
            window.makeKeyAndOrderFront(nil)
        }
    }
}

@main
struct AuraControlApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var statusBarManager = StatusBarManager()
    
    var body: some Scene {
        WindowGroup {
            ContentView(statusBarManager: statusBarManager)
                .frame(minWidth: 500, minHeight: 400)
        }
        .windowStyle(.hiddenTitleBar)
    }
}

struct ContentView: View {
    @StateObject private var viewModel = AuraViewModel()
    @ObservedObject var statusBarManager: StatusBarManager
    
    private var isCompactLayout: Bool {
        NSApplication.shared.windows.first?.frame.width ?? 600 < 700
    }
    
    var body: some View {
        GeometryReader { geometry in
            if geometry.size.width >= 700 {
                HStack(spacing: 0) {
                    deviceListView
                        .frame(width: max(220, min(280, geometry.size.width * 0.28)))
                        .background(Color(white: 0.08))
                    
                    Divider()
                    
                    controlPanelView
                        .frame(maxWidth: .infinity)
                }
            } else {
                VStack(spacing: 0) {
                    compactDeviceListView
                        .frame(height: max(120, min(180, geometry.size.height * 0.25)))
                        .background(Color(white: 0.08))
                    
                    Divider()
                    
                    controlPanelView
                        .frame(maxHeight: .infinity)
                }
            }
        }
        .onAppear {
            statusBarManager.setViewModel(viewModel)
            
            let bootTime = ProcessInfo.processInfo.systemUptime
            let isLikelyBootLaunch = bootTime < 60
            
            if isLikelyBootLaunch {
                print("Boot launch detected, delaying device discovery...")
                DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) {
                    viewModel.findDevices()
                }
            } else {
                viewModel.findDevices()
            }
        }
        .onReceive(viewModel.$devices) { _ in
            statusBarManager.updateFromViewModel()
        }
        .onReceive(viewModel.$selectedDevice) { _ in
            statusBarManager.updateFromViewModel()
        }
    }
    
    private var deviceListView: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("设备列表")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            
            if viewModel.isSearching {
                VStack {
                    Spacer()
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .blue))
                    Text("正在搜索设备...")
                        .foregroundColor(.gray)
                        .font(.system(size: 12))
                        .padding(.top, 8)
                    if viewModel.retryCount > 0 {
                        Text("重试 \(viewModel.retryCount)/\(viewModel.maxRetries)")
                            .foregroundColor(.orange)
                            .font(.system(size: 10))
                            .padding(.top, 4)
                    }
                    Spacer()
                }
            } else if viewModel.groupedDevices.isEmpty {
                VStack {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 28))
                            .foregroundColor(.gray)
                        Text("未找到设备")
                            .foregroundColor(.gray)
                            .font(.system(size: 13))
                        Button("重新搜索") {
                            viewModel.findDevices()
                        }
                        .buttonStyle(.bordered)
                    }
                    Spacer()
                }
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(Array(viewModel.groupedDevices.keys.sorted { $0.rawValue < $1.rawValue }), id: \.self) { deviceType in
                            DeviceTypeSection(
                                deviceType: deviceType,
                                devices: viewModel.groupedDevices[deviceType] ?? [],
                                selectedDevice: $viewModel.selectedDevice,
                                onToggle: { device in
                                    viewModel.toggleDevice(device)
                                }
                            )
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 16)
                }
            }
            
            Spacer()
            
            refreshButton
        }
    }
    
    private var compactDeviceListView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("设备列表")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                
                Spacer()
                
                refreshButtonCompact
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            
            if viewModel.isSearching {
                HStack {
                    Spacer()
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .blue))
                        .scaleEffect(0.8)
                    Text("搜索中...")
                        .foregroundColor(.gray)
                        .font(.system(size: 11))
                    Spacer()
                }
                .frame(maxHeight: .infinity)
            } else if viewModel.groupedDevices.isEmpty {
                HStack {
                    Spacer()
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 20))
                        .foregroundColor(.gray)
                    Text("未找到设备")
                        .foregroundColor(.gray)
                        .font(.system(size: 12))
                    Spacer()
                }
                .frame(maxHeight: .infinity)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Array(viewModel.groupedDevices.keys.sorted { $0.rawValue < $1.rawValue }), id: \.self) { deviceType in
                            ForEach(viewModel.groupedDevices[deviceType] ?? []) { device in
                                CompactDeviceRow(
                                    device: device,
                                    isSelected: viewModel.selectedDevice?.id == device.id,
                                    onSelect: { viewModel.selectedDevice = device },
                                    onToggle: { viewModel.toggleDevice(device) }
                                )
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .frame(maxHeight: .infinity)
            }
        }
    }
    
    private var refreshButton: some View {
        HStack {
            Button(action: { viewModel.findDevices() }) {
                HStack {
                    Image(systemName: "arrow.clockwise")
                    Text("刷新")
                }
                .font(.system(size: 12))
                .foregroundColor(.gray)
                .padding(.vertical, 8)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity)
                .background(Color(white: 0.15))
                .cornerRadius(8)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(12)
    }
    
    private var refreshButtonCompact: some View {
        Button(action: { viewModel.findDevices() }) {
            Image(systemName: "arrow.clockwise")
                .font(.system(size: 12))
                .foregroundColor(.gray)
                .padding(6)
                .background(Color(white: 0.15))
                .cornerRadius(6)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private var controlPanelView: some View {
        GeometryReader { geometry in
            ZStack {
                LinearGradient(
                    colors: [Color.black, Color(white: 0.1)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                
                ScrollView {
                    VStack(spacing: adaptiveSpacing(for: geometry.size)) {
                        headerView(size: geometry.size)
                        selectedDeviceInfoView(size: geometry.size)
                        settingsView(size: geometry.size)
                        controlButtonsView(size: geometry.size)
                        statusView
                    }
                    .padding(adaptivePadding(for: geometry.size))
                }
            }
        }
    }
    
    private func adaptiveSpacing(for size: CGSize) -> CGFloat {
        if size.width < 600 { return 16 }
        if size.width < 800 { return 20 }
        return 28
    }
    
    private func adaptivePadding(for size: CGSize) -> EdgeInsets {
        let horizontal: CGFloat = size.width < 600 ? 24 : (size.width < 900 ? 36 : 50)
        let vertical: CGFloat = size.width < 600 ? 24 : (size.width < 900 ? 36 : 50)
        return EdgeInsets(top: vertical, leading: horizontal, bottom: vertical, trailing: horizontal)
    }
    
    private func headerView(size: CGSize) -> some View {
        let iconSize: CGFloat = size.width < 600 ? 48 : (size.width < 900 ? 56 : 68)
        let titleSize: CGFloat = size.width < 600 ? 22 : (size.width < 900 ? 26 : 32)
        let subtitleSize: CGFloat = size.width < 600 ? 12 : (size.width < 900 ? 13 : 15)
        
        return VStack(spacing: 8) {
            Image(systemName: "lightbulb.circle.fill")
                .font(.system(size: iconSize))
                .foregroundColor(viewModel.selectedDevice?.isLightOn == true ? .yellow : .gray)
            
            Text("AURA 灯光控制")
                .font(.system(size: titleSize, weight: .bold))
                .foregroundColor(.white)
            
            Text("ASUS RGB 灯光控制器")
                .font(.system(size: subtitleSize))
                .foregroundColor(.gray)
        }
    }
    
    private func selectedDeviceInfoView(size: CGSize) -> some View {
        let padding: CGFloat = size.width < 600 ? 12 : (size.width < 900 ? 16 : 20)
        let cornerRadius: CGFloat = size.width < 600 ? 10 : (size.width < 900 ? 12 : 14)
        
        return Group {
            if let device = viewModel.selectedDevice {
                VStack(spacing: 12) {
                    HStack {
                        Image(systemName: device.deviceType.icon)
                            .font(.system(size: size.width < 600 ? 18 : 20))
                            .foregroundColor(.green)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(device.name)
                                .font(.system(size: size.width < 600 ? 13 : 15, weight: .medium))
                                .foregroundColor(.white)
                            Text("\(device.deviceType.rawValue)")
                                .font(.system(size: size.width < 600 ? 11 : 13))
                                .foregroundColor(.gray)
                        }
                        Spacer()
                        Circle()
                            .fill(device.isLightOn ? Color.green : Color.gray)
                            .frame(width: size.width < 600 ? 8 : 10, height: size.width < 600 ? 8 : 10)
                    }
                    .padding(padding)
                    .background(Color.green.opacity(0.1))
                    .cornerRadius(cornerRadius)
                    
                    HStack(spacing: 24) {
                        VStack {
                            Text("Vendor ID")
                                .font(.system(size: size.width < 600 ? 9 : 11))
                                .foregroundColor(.gray)
                            Text("0x\(String(device.vendorId, radix: 16))")
                                .font(.system(size: size.width < 600 ? 11 : 13, weight: .medium))
                                .foregroundColor(.white)
                        }
                        VStack {
                            Text("Product ID")
                                .font(.system(size: size.width < 600 ? 9 : 11))
                                .foregroundColor(.gray)
                            Text("0x\(String(device.productId, radix: 16))")
                                .font(.system(size: size.width < 600 ? 11 : 13, weight: .medium))
                                .foregroundColor(.white)
                        }
                    }
                }
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "hand.point.left")
                        .font(.system(size: size.width < 600 ? 28 : 32))
                        .foregroundColor(.gray)
                    Text("请选择一个设备")
                        .foregroundColor(.gray)
                        .font(.system(size: size.width < 600 ? 13 : 15))
                }
                .padding(.vertical, 16)
            }
        }
    }
    
    private func settingsView(size: CGSize) -> some View {
        let spacing: CGFloat = size.width < 600 ? 12 : (size.width < 900 ? 16 : 20)
        
        return VStack(spacing: spacing) {
            if size.width >= 600 {
                HStack(spacing: spacing * 2) {
                    colorPickerView(size: size)
                    effectPickerView(size: size)
                }
            } else {
                VStack(spacing: spacing) {
                    colorPickerView(size: size)
                    effectPickerView(size: size)
                }
            }
            
            brightnessSliderView(size: size)
        }
    }
    
    private func brightnessSliderView(size: CGSize) -> some View {
        let padding: CGFloat = size.width < 600 ? 12 : (size.width < 900 ? 16 : 20)
        let cornerRadius: CGFloat = size.width < 600 ? 10 : (size.width < 900 ? 12 : 14)
        let titleSize: CGFloat = size.width < 600 ? 13 : (size.width < 900 ? 14 : 15)
        
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("亮度")
                    .font(.system(size: titleSize, weight: .semibold))
                    .foregroundColor(.white)
                
                Spacer()
                
                Text("\(Int(viewModel.brightness * 100))%")
                    .font(.system(size: size.width < 600 ? 11 : 13, weight: .medium))
                    .foregroundColor(.gray)
            }
            
            HStack(spacing: 12) {
                Image(systemName: "sun.min")
                    .font(.system(size: size.width < 600 ? 12 : 14))
                    .foregroundColor(.gray)
                
                Slider(value: $viewModel.brightness, in: 0...1, step: 0.05)
                    .accentColor(.yellow)
                    .onChange(of: viewModel.brightness) { _ in
                        viewModel.applySettings()
                    }
                
                Image(systemName: "sun.max.fill")
                    .font(.system(size: size.width < 600 ? 12 : 14))
                    .foregroundColor(.yellow)
            }
        }
        .padding(padding)
        .background(Color(white: 0.12))
        .cornerRadius(cornerRadius)
    }
    
    private func colorPickerView(size: CGSize) -> some View {
        let padding: CGFloat = size.width < 600 ? 12 : (size.width < 900 ? 16 : 20)
        let cornerRadius: CGFloat = size.width < 600 ? 10 : (size.width < 900 ? 12 : 14)
        let titleSize: CGFloat = size.width < 600 ? 13 : (size.width < 900 ? 14 : 15)
        let buttonSize: CGFloat = size.width < 600 ? 24 : (size.width < 900 ? 28 : 32)
        
        return VStack(alignment: .leading, spacing: 12) {
            Text("颜色")
                .font(.system(size: titleSize, weight: .semibold))
                .foregroundColor(.white)
            
            HStack(spacing: size.width < 600 ? 6 : 8) {
                ForEach(presetColors, id: \.self) { color in
                    ColorButton(
                        color: color,
                        isSelected: viewModel.selectedColor.hexString == color.hexString,
                        size: buttonSize,
                        action: {
                            viewModel.selectedColor = color
                            viewModel.applySettings()
                        }
                    )
                }
            }
            
            HStack(spacing: 12) {
                Text("自定义:")
                    .font(.system(size: size.width < 600 ? 10 : 12))
                    .foregroundColor(.gray)
                
                ColorPicker("", selection: Binding(
                    get: { Color(red: Double(viewModel.selectedColor.r) / 255,
                                 green: Double(viewModel.selectedColor.g) / 255,
                                 blue: Double(viewModel.selectedColor.b) / 255) },
                    set: { nsColor in
                        let nsColor = NSColor(nsColor)
                        viewModel.selectedColor = CommandColor(
                            r: UInt8(nsColor.redComponent * 255),
                            g: UInt8(nsColor.greenComponent * 255),
                            b: UInt8(nsColor.blueComponent * 255)
                        )
                        viewModel.applySettings()
                    }
                ))
                .labelsHidden()
                .frame(width: size.width < 600 ? 32 : 40, height: size.width < 600 ? 26 : 30)
            }
        }
        .padding(padding)
        .background(Color(white: 0.12))
        .cornerRadius(cornerRadius)
    }
    
    private func effectPickerView(size: CGSize) -> some View {
        let padding: CGFloat = size.width < 600 ? 12 : (size.width < 900 ? 16 : 20)
        let cornerRadius: CGFloat = size.width < 600 ? 10 : (size.width < 900 ? 12 : 14)
        let titleSize: CGFloat = size.width < 600 ? 13 : (size.width < 900 ? 14 : 15)
        let pickerWidth: CGFloat = size.width < 600 ? 140 : (size.width < 900 ? 170 : 200)
        
        return VStack(alignment: .leading, spacing: 12) {
            Text("效果模式")
                .font(.system(size: titleSize, weight: .semibold))
                .foregroundColor(.white)
            
            Picker("", selection: $viewModel.selectedEffect) {
                ForEach(AuraEffect.effects, id: \.self) { effect in
                    HStack {
                        Image(systemName: effectIcon(for: effect))
                        Text(effect.name)
                    }
                    .tag(effect)
                }
            }
            .pickerStyle(MenuPickerStyle())
            .frame(width: pickerWidth)
            .onChange(of: viewModel.selectedEffect) { _ in
                viewModel.applySettings()
            }
            
            if viewModel.selectedEffect.isColorable {
                Text("此效果支持自定义颜色")
                    .font(.system(size: size.width < 600 ? 9 : 11))
                    .foregroundColor(.green)
            } else {
                Text("此效果使用内置颜色")
                    .font(.system(size: size.width < 600 ? 9 : 11))
                    .foregroundColor(.orange)
            }
        }
        .padding(padding)
        .background(Color(white: 0.12))
        .cornerRadius(cornerRadius)
    }
    
    private var presetColors: [CommandColor] {
        [.red, .green, .blue, .yellow, .cyan, .magenta, .orange, .purple, .pink, .white]
    }
    
    private func effectIcon(for effect: AuraEffect) -> String {
        switch effect {
        case .off: return "power"
        case .static: return "sun.max.fill"
        case .breathing: return "wind"
        case .flashing: return "bolt.fill"
        case .spectrumCycle: return "circle.lefthalf.filled"
        case .rainbow: return "rainbow"
        case .spectrumCycleBreathing: return "waveform.path"
        case .chaseFade: return "arrow.right"
        case .spectrumCycleChaseFade: return "arrow.triangle.2.circlepath"
        case .chase: return "arrowshape.right.fill"
        case .spectrumCycleChase: return "arrow.triangle.swap"
        case .spectrumCycleWave: return "water.waves"
        case .chaseRainbowPulse: return "sparkles"
        case .starryNight: return "star.fill"
        case .music: return "music.note"
        case .direct: return "paintpalette.fill"
        }
    }
    
    private func controlButtonsView(size: CGSize) -> some View {
        let buttonSize: CGFloat = size.width < 600 ? 64 : (size.width < 900 ? 72 : 85)
        let iconSize: CGFloat = size.width < 600 ? 24 : (size.width < 900 ? 28 : 34)
        let spacing: CGFloat = size.width < 600 ? 24 : (size.width < 900 ? 36 : 48)
        
        return HStack(spacing: spacing) {
            ControlButton(
                title: "开启灯光",
                icon: "sun.max.fill",
                color: .yellow,
                isLoading: viewModel.isProcessing && viewModel.pendingAction == .on,
                isEnabled: viewModel.selectedDevice != nil && !viewModel.isProcessing && viewModel.selectedDevice?.isLightOn == false,
                buttonSize: buttonSize,
                iconSize: iconSize,
                action: { viewModel.turnOn() }
            )
            
            ControlButton(
                title: "关闭灯光",
                icon: "moon.fill",
                color: .purple,
                isLoading: viewModel.isProcessing && viewModel.pendingAction == .off,
                isEnabled: viewModel.selectedDevice != nil && !viewModel.isProcessing && viewModel.selectedDevice?.isLightOn == true,
                buttonSize: buttonSize,
                iconSize: iconSize,
                action: { viewModel.turnOff() }
            )
        }
    }
    
    private var statusView: some View {
        VStack(spacing: 8) {
            if let error = viewModel.errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                    Text(error)
                        .foregroundColor(.red)
                        .font(.system(size: 12))
                }
                .padding(12)
                .background(Color.red.opacity(0.1))
                .cornerRadius(8)
            }
            
            if let device = viewModel.selectedDevice {
                HStack {
                    Image(systemName: device.isLightOn ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(device.isLightOn ? .green : .gray)
                    Text(device.isLightOn ? "灯光已开启" : "灯光已关闭")
                        .foregroundColor(device.isLightOn ? .green : .gray)
                        .font(.system(size: 12))
                }
            }
        }
    }
}

struct DeviceTypeSection: View {
    let deviceType: AuraDeviceType
    let devices: [HIDDevice]
    @Binding var selectedDevice: HIDDevice?
    let onToggle: (HIDDevice) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: deviceType.icon)
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
                Text(deviceType.rawValue)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.gray)
                Text("(\(devices.count))")
                    .font(.system(size: 10))
                    .foregroundColor(.gray)
            }
            .padding(.leading, 4)
            
            ForEach(devices) { device in
                DeviceRow(
                    device: device,
                    isSelected: selectedDevice?.id == device.id,
                    onSelect: { selectedDevice = device },
                    onToggle: { onToggle(device) }
                )
            }
        }
    }
}

struct DeviceRow: View {
    let device: HIDDevice
    let isSelected: Bool
    let onSelect: () -> Void
    let onToggle: () -> Void
    
    var body: some View {
        HStack(spacing: 10) {
            Button(action: onSelect) {
                HStack(spacing: 10) {
                    Circle()
                        .fill(device.isLightOn ? Color.yellow : Color.gray.opacity(0.3))
                        .frame(width: 6, height: 6)
                    
                    VStack(alignment: .leading, spacing: 1) {
                        Text(device.name)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(isSelected ? .white : .gray)
                            .lineLimit(1)
                        Text("PID: 0x\(String(device.productId, radix: 16))")
                            .font(.system(size: 9))
                            .foregroundColor(.gray.opacity(0.7))
                    }
                    
                    Spacer()
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(isSelected ? Color.blue.opacity(0.3) : Color.clear)
                .cornerRadius(6)
            }
            .buttonStyle(PlainButtonStyle())
            
            Button(action: onToggle) {
                Image(systemName: device.isLightOn ? "lightbulb.fill" : "lightbulb")
                    .font(.system(size: 14))
                    .foregroundColor(device.isLightOn ? .yellow : .gray)
                    .frame(width: 28, height: 28)
                    .background(Color(white: 0.15))
                    .cornerRadius(6)
            }
            .buttonStyle(PlainButtonStyle())
            .onHover { hovering in
                if hovering { NSCursor.pointingHand.push() }
                else { NSCursor.pop() }
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 6)
                .stroke(isSelected ? Color.blue.opacity(0.5) : Color.clear, lineWidth: 1)
        )
    }
}

struct CompactDeviceRow: View {
    let device: HIDDevice
    let isSelected: Bool
    let onSelect: () -> Void
    let onToggle: () -> Void
    
    var body: some View {
        HStack(spacing: 8) {
            Button(action: onSelect) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(device.isLightOn ? Color.yellow : Color.gray.opacity(0.3))
                        .frame(width: 6, height: 6)
                    
                    VStack(alignment: .leading, spacing: 1) {
                        Text(device.name)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(isSelected ? .white : .gray)
                            .lineLimit(1)
                        Text(device.deviceType.rawValue)
                            .font(.system(size: 9))
                            .foregroundColor(.gray.opacity(0.7))
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(isSelected ? Color.blue.opacity(0.3) : Color(white: 0.12))
                .cornerRadius(8)
            }
            .buttonStyle(PlainButtonStyle())
            
            Button(action: onToggle) {
                Image(systemName: device.isLightOn ? "lightbulb.fill" : "lightbulb")
                    .font(.system(size: 14))
                    .foregroundColor(device.isLightOn ? .yellow : .gray)
                    .frame(width: 28, height: 28)
                    .background(Color(white: 0.15))
                    .cornerRadius(6)
            }
            .buttonStyle(PlainButtonStyle())
        }
    }
}

struct ControlButton: View {
    let title: String
    let icon: String
    let color: Color
    let isLoading: Bool
    let isEnabled: Bool
    let buttonSize: CGFloat
    let iconSize: CGFloat
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(isEnabled ? color.opacity(0.2) : Color.gray.opacity(0.1))
                        .frame(width: buttonSize, height: buttonSize)
                    
                    if isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: color))
                            .scaleEffect(1.2)
                    } else {
                        Image(systemName: icon)
                            .font(.system(size: iconSize))
                            .foregroundColor(isEnabled ? color : .gray)
                    }
                }
                
                Text(title)
                    .font(.system(size: buttonSize < 70 ? 12 : 14, weight: .medium))
                    .foregroundColor(isEnabled ? .white : .gray)
            }
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(!isEnabled)
        .scaleEffect(isEnabled ? 1.0 : 0.95)
        .animation(.easeInOut(duration: 0.2), value: isEnabled)
        .onHover { hovering in
            if isEnabled && hovering { NSCursor.pointingHand.push() }
            else { NSCursor.pop() }
        }
    }
}

struct ColorButton: View {
    let color: CommandColor
    let isSelected: Bool
    let size: CGFloat
    let action: () -> Void
    
    private var swiftColor: Color {
        Color(red: Double(color.r) / 255, green: Double(color.g) / 255, blue: Double(color.b) / 255)
    }
    
    var body: some View {
        Button(action: action) {
            Circle()
                .fill(swiftColor)
                .frame(width: size, height: size)
                .overlay(
                    Circle()
                        .stroke(isSelected ? Color.white : Color.clear, lineWidth: 2)
                )
                .overlay(
                    Image(systemName: "checkmark")
                        .font(.system(size: size * 0.35, weight: .bold))
                        .foregroundColor(isSelected ? (isLightColor ? .black : .white) : .clear)
                )
        }
        .buttonStyle(PlainButtonStyle())
        .onHover { hovering in
            if hovering { NSCursor.pointingHand.push() }
            else { NSCursor.pop() }
        }
    }
    
    private var isLightColor: Bool {
        let luminance = (0.299 * Double(color.r) + 0.587 * Double(color.g) + 0.114 * Double(color.b)) / 255
        return luminance > 0.5
    }
}

class AuraViewModel: ObservableObject {
    @Published var devices: [HIDDevice] = []
    @Published var groupedDevices: [AuraDeviceType: [HIDDevice]] = [:]
    @Published var selectedDevice: HIDDevice?
    @Published var isSearching = false
    @Published var isProcessing = false
    @Published var errorMessage: String?
    @Published var pendingAction: LightAction?
    @Published var selectedColor: CommandColor = .white
    @Published var selectedEffect: AuraEffect = .static
    @Published var brightness: Double = 1.0
    
    var onDevicesUpdate: (([HIDDevice]) -> Void)?
    
    private let settingsManager = SettingsManager.shared
    var retryCount = 0
    let maxRetries = 5
    private var retryTimer: Timer?
    
    enum LightAction {
        case on
        case off
    }
    
    func findDevices() {
        findDevices(isRetry: false)
    }
    
    private func findDevices(isRetry: Bool) {
        if !isRetry {
            retryCount = 0
            retryTimer?.invalidate()
            retryTimer = nil
        }
        
        isSearching = true
        errorMessage = nil
        if !isRetry {
            selectedDevice = nil
        }
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let foundDevices = findAuraDevices()
            
            DispatchQueue.main.async {
                self?.devices = foundDevices
                self?.groupedDevices = groupDevicesByType(foundDevices)
                self?.isSearching = false
                self?.onDevicesUpdate?(foundDevices)
                
                if foundDevices.isEmpty {
                    self?.retryCount += 1
                    
                    if self?.retryCount ?? 0 < self?.maxRetries ?? 5 {
                        let delay: TimeInterval
                        if self?.retryCount ?? 0 == 1 {
                            delay = 3.0
                        } else if self?.retryCount ?? 0 == 2 {
                            delay = 5.0
                        } else {
                            delay = 10.0
                        }
                        
                        self?.errorMessage = "未找到设备，\(Int(delay))秒后重试 (\(self?.retryCount ?? 0)/\(self?.maxRetries ?? 5))..."
                        
                        self?.retryTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { _ in
                            self?.findDevices(isRetry: true)
                        }
                    } else {
                        self?.errorMessage = "未找到 ASUS Aura 设备，请确保设备已连接并检查驱动程序"
                    }
                } else {
                    self?.retryCount = 0
                    if let matchingDevice = self?.settingsManager.findMatchingDevice(in: foundDevices) {
                        self?.selectedDevice = matchingDevice
                        self?.loadLastSettings()
                        self?.autoApplyLastOperation()
                    } else if let firstType = self?.groupedDevices.keys.sorted(by: { $0.rawValue < $1.rawValue }).first,
                              let firstDevice = self?.groupedDevices[firstType]?.first {
                        self?.selectedDevice = firstDevice
                    }
                }
            }
        }
    }
    
    func loadLastSettings() {
        if let lastColor = settingsManager.getLastColor() {
            selectedColor = lastColor
        }
        if let lastEffect = settingsManager.getLastEffect() {
            selectedEffect = lastEffect
        }
        if let lastBrightness = settingsManager.getLastBrightness() {
            brightness = lastBrightness
        }
    }
    
    func autoApplyLastOperation() {
        guard let device = selectedDevice else { return }
        guard let lastLightOn = settingsManager.getLastLightState() else { return }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            if lastLightOn {
                if !device.isLightOn {
                    self?.turnOn()
                }
            } else {
                if device.isLightOn {
                    self?.turnOff()
                }
            }
        }
    }
    
    func toggleDevice(_ device: HIDDevice) {
        if device.isLightOn {
            selectedDevice = device
            turnOff()
        } else {
            selectedDevice = device
            turnOn()
        }
    }
    
    func turnOn() {
        guard let device = selectedDevice else { return }
        
        isProcessing = true
        pendingAction = .on
        errorMessage = nil
        
        let color = selectedColor.withBrightness(brightness)
        let effect = selectedEffect
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            do {
                let controller = AuraUSBController(device: device)
                try controller.setEffectOn(color: color, effect: effect)
                
                DispatchQueue.main.async {
                    device.isLightOn = true
                    device.currentColor = color
                    device.currentEffect = effect
                    self?.isProcessing = false
                    self?.pendingAction = nil
                    self?.objectWillChange.send()
                    
                    self?.settingsManager.saveLastOperation(
                        device: device,
                        isLightOn: true,
                        color: self?.selectedColor ?? .white,
                        effect: effect,
                        brightness: self?.brightness ?? 1.0
                    )
                }
            } catch {
                DispatchQueue.main.async {
                    self?.errorMessage = "开启灯光失败: \(error.localizedDescription)"
                    self?.isProcessing = false
                    self?.pendingAction = nil
                }
            }
        }
    }
    
    func turnOff() {
        guard let device = selectedDevice else { return }
        
        isProcessing = true
        pendingAction = .off
        errorMessage = nil
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            do {
                let controller = AuraUSBController(device: device)
                try controller.setEffectOff()
                
                DispatchQueue.main.async {
                    device.isLightOn = false
                    self?.isProcessing = false
                    self?.pendingAction = nil
                    self?.objectWillChange.send()
                    
                    self?.settingsManager.saveLastOperation(
                        device: device,
                        isLightOn: false,
                        color: self?.selectedColor ?? .white,
                        effect: self?.selectedEffect ?? .static,
                        brightness: self?.brightness ?? 1.0
                    )
                }
            } catch {
                DispatchQueue.main.async {
                    self?.errorMessage = "关闭灯光失败: \(error.localizedDescription)"
                    self?.isProcessing = false
                    self?.pendingAction = nil
                }
            }
        }
    }
    
    func applySettings() {
        guard selectedDevice != nil, !isProcessing else { return }
        turnOn()
    }
}
