#!/bin/bash

set -e

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$PROJECT_DIR/.build"
APP_NAME="AuraControl.app"
APP_DIR="$PROJECT_DIR/$APP_NAME"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

echo "🔨 开始构建 AuraControl 应用..."

echo "📦 编译项目..."
cd "$PROJECT_DIR"
swift build -c release

echo "📁 创建应用包结构..."
rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR"
mkdir -p "$RESOURCES_DIR"

echo "📋 复制可执行文件..."
cp "$BUILD_DIR/release/AuraControl" "$MACOS_DIR/AuraControl"

echo "📝 复制 Info.plist..."
cp "$PROJECT_DIR/Sources/AuraControl/Info.plist" "$CONTENTS_DIR/Info.plist"

echo "🔐 应用 entitlements..."
codesign --force --deep --sign - "$APP_DIR" --entitlements "$PROJECT_DIR/AuraControl.entitlements" --options runtime

echo "✅ 构建完成！"
echo "📍 应用位置: $APP_DIR"
echo ""
echo "💡 提示:"
echo "   - 双击 $APP_NAME 即可运行"
echo "   - 可以拖拽到 Applications 文件夹安装"
echo "   - 首次运行可能需要在系统偏好设置中允许"
