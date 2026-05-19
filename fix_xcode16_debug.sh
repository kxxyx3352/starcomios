#!/bin/bash

echo "🔧 修复 Xcode 16 调试器问题"
echo "================================"
echo ""

# 1. 关闭所有进程
echo "1️⃣ 关闭 Xcode 和模拟器..."
killall -9 Xcode 2>/dev/null
killall -9 Simulator 2>/dev/null
killall -9 com.apple.CoreSimulator.CoreSimulatorService 2>/dev/null
sleep 3

# 2. 设置 Xcode 16 兼容模式
echo "2️⃣ 配置 Xcode 16 调试器兼容模式..."
defaults write com.apple.dt.Xcode IDEDebuggerFeatureSetting 12
defaults write com.apple.dt.Xcode DVTDisableMainThreadChecker 1
defaults write com.apple.dt.Xcode IDEPreferLogStreaming -bool NO
defaults write com.apple.CoreSimulator.CoreSimulatorService ConnectHardwareKeyboard 0

# 3. 清理缓存
echo "3️⃣ 清理所有缓存..."
rm -rf ~/Library/Developer/Xcode/DerivedData
rm -rf ~/Library/Caches/com.apple.dt.Xcode
rm -rf ~/Library/Developer/Xcode/iOS\ DeviceSupport/*

# 4. 重置模拟器
echo "4️⃣ 重置模拟器..."
xcrun simctl shutdown all
xcrun simctl erase all 2>/dev/null || echo "   部分模拟器无法重置（正常）"

# 5. 清理项目
echo "5️⃣ 清理项目..."
cd /Users/tuguowei/IdeaProjects/STARCom-iOS
xcodebuild clean -project STARCom.xcodeproj -scheme STARCom -quiet

# 6. 重启 CoreSimulator
echo "6️⃣ 重启 CoreSimulator 服务..."
launchctl remove com.apple.CoreSimulator.CoreSimulatorService 2>/dev/null
sleep 2

echo ""
echo "✅ 修复完成！"
echo ""
echo "📱 现在请按以下步骤操作："
echo ""
echo "   1. 打开 Xcode:"
echo "      open STARCom.xcodeproj"
echo ""
echo "   2. 在 Xcode 中："
echo "      - 选择 Product → Scheme → STARCom"
echo "      - 选择模拟器: iPhone 15 或 iPhone 16 Pro"
echo "      - 按 Cmd + R 运行"
echo ""
echo "   3. 如果仍然无法调试："
echo "      - 尝试重启 Mac"
echo "      - 或使用真机调试"
echo ""
echo "💡 Xcode 16 调试器变化："
echo "   - Xcode 16 使用了新的调试引擎"
echo "   - 某些情况下需要额外的权限配置"
echo "   - 如果问题持续，可以降级到 Xcode 15"
echo ""
