#!/bin/bash

echo "🚀 STARCom iOS 快速运行脚本"
echo "================================"

# 1. 编译项目
echo "1️⃣ 编译项目..."
xcodebuild -project STARCom.xcodeproj -scheme STARCom -destination 'platform=iOS Simulator,id=B9050221-C607-4784-8F1D-C05FB36C1A76' -quiet build

if [ $? -ne 0 ]; then
    echo "❌ 编译失败！"
    exit 1
fi

echo "✅ 编译成功"

# 2. 启动模拟器（如果未启动）
echo "2️⃣ 检查模拟器..."
BOOTED=$(xcrun simctl list devices | grep "B9050221-C607-4784-8F1D-C05FB36C1A76" | grep "Booted")
if [ -z "$BOOTED" ]; then
    echo "   启动 iPhone 15 模拟器..."
    xcrun simctl boot B9050221-C607-4784-8F1D-C05FB36C1A76
    open -a Simulator
    sleep 3
else
    echo "   模拟器已运行"
fi

# 3. 安装应用
echo "3️⃣ 安装应用到模拟器..."
xcrun simctl install B9050221-C607-4784-8F1D-C05FB36C1A76 ~/Library/Developer/Xcode/DerivedData/STARCom-fgoycanqrwdrnrbhljywlvxfafyx/Build/Products/Debug-iphonesimulator/STARCom.app

# 4. 启动应用
echo "4️⃣ 启动应用..."
xcrun simctl launch B9050221-C607-4784-8F1D-C05FB36C1A76 com.huafei.bluetooth

echo ""
echo "✅ 应用已启动！"
echo ""
echo "📱 查看日志："
echo "   在新终端运行: ./view_logs.sh"
echo ""
echo "🔄 修改代码后重新运行："
echo "   ./run.sh"
echo ""
