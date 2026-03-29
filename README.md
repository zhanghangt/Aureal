> 黑苹果灯光控制，纯AI生成，问题不少，取用自测。

# Aureal

<p align="center">
  <img src="https://img.shields.io/badge/platform-macOS%2011%2B-blue" alt="Platform">
  <img src="https://img.shields.io/badge/license-MIT-green" alt="License">
  <img src="https://img.shields.io/badge/Swift-5.5-orange" alt="Swift">
</p>

ASUS Aura RGB 灯光控制器 - 一款用于控制 ASUS Aura 兼容设备的 macOS 原生应用。

## 功能特性

- 🔍 **自动设备发现** - 自动检测已连接的 ASUS Aura 兼容设备
- 🎨 **丰富的灯光效果** - 支持 16 种灯光效果
  - 静态、呼吸、闪烁、彩虹、星空、音乐律动等
- 🌈 **自定义颜色** - 预设颜色快速选择 + 自定义颜色选择器
- 💡 **亮度调节** - 实时调整灯光亮度
- 📱 **系统托盘** - 菜单栏快速控制，无需打开主窗口
- 💾 **设置记忆** - 自动保存并恢复上次的灯光设置
- ⌨️ **命令行工具** - 提供 `aura-on` 和 `aura-off` 命令行工具

## 支持的设备

支持以下 ASUS Aura Product ID 的设备：

| Product ID | 说明       |
| ---------- | -------- |
| `0x18f3`   | Aura 控制器 |
| `0x1872`   | Aura 控制器 |
| `0x1867`   | Aura 控制器 |
| `0x1889`   | Aura 控制器 |
| `0x19af`   | Aura 控制器 |

支持设备类型：主板、内存、CPU、显卡、键盘、鼠标、耳机、灯带、风扇、散热器等。

## 系统要求

- macOS 11.0 (Big Sur) 或更高版本
- Xcode 13.0+ (用于编译)

## 安装

### 方式一：自行编译

```bash
# 克隆仓库
git clone https://github.com/zhanghangt/Aureal.git
cd Aureal

# 构建应用
./build.sh

# 构建完成后，AuraControl.app 将生成在项目根目录
# 双击运行或拖拽到 Applications 文件夹
```

### 方式二：使用 Swift Package Manager

```bash
# 编译命令行工具
swift build -c release

# 编译后的可执行文件位于 .build/release/ 目录
```

## 使用方法

### GUI 应用

1. 启动 `AuraControl.app`
2. 应用将自动搜索已连接的 Aura 设备
3. 从左侧设备列表选择要控制的设备
4. 选择颜色、效果模式和亮度
5. 点击"开启灯光"按钮

### 系统托盘

应用启动后会在菜单栏显示 "Aureal" 图标，点击可快速：

- 查看设备状态
- 开启/关闭所有设备
- 刷新设备列表
- 显示主窗口

### 命令行工具

```bash
# 开启灯光（使用默认白色静态效果）
./aura-on

# 关闭灯光
./aura-off
```

## 灯光效果说明

| 效果     | 支持自定义颜色 | 说明        |
| ------ | ------- | --------- |
| 静态     | ✅       | 恒定颜色      |
| 呼吸     | ✅       | 渐变呼吸效果    |
| 闪烁     | ✅       | 闪烁效果      |
| 光谱循环   | ❌       | 自动循环光谱颜色  |
| 彩虹     | ❌       | 彩虹渐变效果    |
| 光谱呼吸   | ❌       | 呼吸 + 光谱循环 |
| 追逐渐变   | ✅       | 追逐渐变效果    |
| 光谱追逐渐变 | ❌       | 追逐 + 光谱循环 |
| 追逐     | ✅       | 追逐效果      |
| 光谱追逐   | ❌       | 追逐 + 光谱循环 |
| 光谱波浪   | ❌       | 波浪效果      |
| 彩虹脉冲   | ❌       | 彩虹脉冲效果    |
| 星空     | ❌       | 星空闪烁效果    |
| 音乐     | ❌       | 音乐律动效果    |

## 项目结构

```
Aureal/
├── Sources/
│   ├── AuraCore/           # 核心库
│   │   └── AuraCore.swift  # 设备发现、USB控制、效果定义
│   ├── AuraControl/        # GUI 应用
│   │   ├── AuraControlApp.swift    # 主应用入口
│   │   ├── SettingsManager.swift   # 设置管理
│   │   └── StatusBarManager.swift  # 系统托盘管理
│   ├── aura-on/            # 开灯命令行工具
│   │   └── main.swift
│   └── aura-off/           # 关灯命令行工具
│       └── main.swift
├── Package.swift           # Swift Package 配置
├── build.sh               # 构建脚本
└── AuraControl.entitlements
```

## 开发

### 环境设置

```bash
# 安装 Xcode Command Line Tools
xcode-select --install

# 克隆项目
git clone https://github.com/zhanghangt/Aureal.git
cd Aureal
```

### 编译

```bash
# Debug 模式
swift build

# Release 模式
swift build -c release

# 构建 .app 包
./build.sh
```

### 权限说明

应用需要以下权限：

- **USB 访问权限** - 用于与 Aura 设备通信
- 首次运行时，系统会提示授权

## 技术实现

- **SwiftUI** - 现代化的声明式 UI 框架
- **IOKit/HID** - 底层 USB HID 设备通信
- **Combine** - 响应式数据流管理

## 常见问题

### 找不到设备？

1. 确保设备已正确连接
2. 检查设备是否在支持列表中
3. 尝试重新插拔设备
4. 查看控制台输出获取详细信息

### 权限问题？

如果应用无法控制设备：

1. 打开"系统偏好设置" > "安全性与隐私" > "隐私"
2. 检查"辅助功能"权限
3. 重启应用

### 如何添加新设备支持？

在 `Sources/AuraCore/AuraCore.swift` 中的 `AuraProductIDs` 数组添加新的 Product ID：

```swift
public let AuraProductIDs: [Int] = [
    0x18f3,
    0x1872,
    // 添加新的 Product ID
]
```

## 致谢

本项目使用 [Trae-cn GLM-5 Vibe Coding](https://trae.ai) 生成。

## License

MIT License

Copyright (c) 2025

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
